import { initializeApp } from "firebase-admin/app";
import { FieldValue, Timestamp, getFirestore } from "firebase-admin/firestore";
import { HttpsError, onCall } from "firebase-functions/v2/https";

initializeApp();

const db = getFirestore();

export const redeemReward = onCall(async (request) => {
  const uid = request.auth?.uid;
  const rewardId = request.data?.rewardId;
  if (!uid) {
    throw new HttpsError("unauthenticated", "Sign in to redeem a reward.");
  }
  if (typeof rewardId !== "string" || rewardId.length === 0) {
    throw new HttpsError("invalid-argument", "A reward ID is required.");
  }

  const profileRef = db.collection("users").doc(uid);
  const rewardRef = db.collection("rewards").doc(rewardId);
  const redemptionRef = profileRef.collection("redemptions").doc();
  const transactionRef = profileRef.collection("transactions").doc();

  await db.runTransaction(async (transaction) => {
    const [profileSnapshot, rewardSnapshot] = await Promise.all([
      transaction.get(profileRef),
      transaction.get(rewardRef),
    ]);
    if (!profileSnapshot.exists || !rewardSnapshot.exists) {
      throw new HttpsError("not-found", "The profile or reward was not found.");
    }

    const profile = profileSnapshot.data()!;
    const reward = rewardSnapshot.data()!;
    const cost = reward.points;
    const stock = reward.stock;
    if (
      reward.isAvailable !== true ||
      !Number.isSafeInteger(cost) ||
      cost <= 0 ||
      !Number.isSafeInteger(stock) ||
      stock <= 0
    ) {
      throw new HttpsError("failed-precondition", "This reward is unavailable.");
    }
    const balance = profile.availablePoints;
    const pointsSpent = profile.totalPointsSpent;
    if (
      !Number.isSafeInteger(balance) ||
      balance < cost ||
      !Number.isSafeInteger(pointsSpent) ||
      pointsSpent < 0 ||
      !Number.isSafeInteger(balance - cost) ||
      !Number.isSafeInteger(pointsSpent + cost)
    ) {
      throw new HttpsError("failed-precondition", "There are not enough points.");
    }

    transaction.update(profileRef, {
      availablePoints: balance - cost,
      totalPointsSpent: pointsSpent + cost,
    });
    transaction.update(rewardRef, { stock: stock - 1 });
    transaction.set(redemptionRef, {
      rewardId,
      rewardName: reward.name ?? rewardId,
      points: cost,
      status: "Redeemed",
      createdAt: FieldValue.serverTimestamp(),
    });
    transaction.set(transactionRef, {
      type: "Redeemed",
      amount: -cost,
      details: reward.name ?? rewardId,
      status: "Completed",
      createdAt: FieldValue.serverTimestamp(),
    });
  });

  return { success: true };
});

export const reviewActivitySubmission = onCall(async (request) => {
  if (request.auth?.token.admin !== true) {
    throw new HttpsError("permission-denied", "Administrator access is required.");
  }
  const { userId, submissionId, decision, feedback = "" } = request.data ?? {};
  if (
    typeof userId !== "string" ||
    typeof submissionId !== "string" ||
    (decision !== "Approved" && decision !== "Rejected") ||
    typeof feedback !== "string" ||
    feedback.length > 1000
  ) {
    throw new HttpsError("invalid-argument", "Invalid submission review request.");
  }

  const profileRef = db.collection("users").doc(userId);
  const submissionRef = profileRef.collection("submissions").doc(submissionId);
  const transactionRef = profileRef.collection("transactions").doc();

  await db.runTransaction(async (transaction) => {
    const submissionSnapshot = await transaction.get(submissionRef);
    if (!submissionSnapshot.exists) {
      throw new HttpsError("not-found", "The submission was not found.");
    }
    const submission = submissionSnapshot.data()!;
    if (submission.status !== "Pending") {
      throw new HttpsError("failed-precondition", "The submission was already reviewed.");
    }

    const profileSnapshot = await transaction.get(profileRef);
    if (!profileSnapshot.exists) {
      throw new HttpsError("not-found", "The user profile was not found.");
    }

    let award = 0;
    let activityName = submission.activityTitle ?? "Eco activity";
    if (decision === "Approved") {
      const activityRef = db.collection("activities").doc(submission.activityId);
      const activitySnapshot = await transaction.get(activityRef);
      if (!activitySnapshot.exists) {
        throw new HttpsError("not-found", "The activity catalogue item was not found.");
      }
      const activity = activitySnapshot.data()!;
      if (!Number.isSafeInteger(activity.points) || activity.points <= 0) {
        throw new HttpsError("failed-precondition", "The activity has an invalid points value.");
      }
      const dailyLimit = activity.dailyLimit;
      const submissionDate = submission.date;
      if (!Number.isSafeInteger(dailyLimit) || dailyLimit < 1) {
        throw new HttpsError("failed-precondition", "The activity daily limit is invalid.");
      }
      if (!(submissionDate instanceof Timestamp)) {
        throw new HttpsError("failed-precondition", "The submission date is invalid.");
      }
      const sameActivity = await transaction.get(
        profileRef.collection("submissions")
          .where("activityId", "==", submission.activityId),
      );
      const day = submissionDate.toDate().toISOString().slice(0, 10);
      const approvedOnDay = sameActivity.docs.filter((doc) => {
        const prior = doc.data();
        return prior.status === "Approved" &&
          prior.date instanceof Timestamp &&
          prior.date.toDate().toISOString().slice(0, 10) === day;
      }).length;
      if (approvedOnDay >= dailyLimit) {
        throw new HttpsError(
          "failed-precondition",
          "This account reached the activity's daily limit.",
        );
      }
      award = activity.points;
      activityName = activity.title ?? activityName;
      const profile = profileSnapshot.data()!;
      const balance = profile.availablePoints;
      const lifetimePoints = profile.lifetimePoints;
      if (
        !Number.isSafeInteger(balance) ||
        balance < 0 ||
        !Number.isSafeInteger(lifetimePoints) ||
        lifetimePoints < 0 ||
        !Number.isSafeInteger(balance + award) ||
        !Number.isSafeInteger(lifetimePoints + award)
      ) {
        throw new HttpsError("failed-precondition", "The profile point totals are invalid.");
      }
      transaction.update(profileRef, {
        availablePoints: balance + award,
        lifetimePoints: lifetimePoints + award,
      });
      transaction.set(transactionRef, {
        type: "Earned",
        amount: award,
        details: activityName,
        status: "Approved",
        createdAt: FieldValue.serverTimestamp(),
      });
    }

    transaction.update(submissionRef, {
      status: decision,
      adminFeedback: feedback,
      reviewedAt: FieldValue.serverTimestamp(),
    });
  });

  return { success: true };
});

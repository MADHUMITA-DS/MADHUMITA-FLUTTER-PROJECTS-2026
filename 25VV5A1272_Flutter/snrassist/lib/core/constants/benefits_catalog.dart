import '../../models/benefit.dart';
import '../../models/enums.dart';

/// Curated fallback directory of senior benefits. Served whenever the
/// Firestore `benefits` collection is still empty on first install, so the
/// vault and the dashboard perks shortcut always have meaningful content
/// instead of an empty state.
const List<Benefit> defaultBenefits = [
  Benefit(
    id: 'default-bus-1',
    category: BenefitCategory.bus,
    title: 'Free bus travel for senior citizens',
    discountDescription: '100% — free city & inter-city bus rides',
    eligibility: 'Indian nationals aged 60 and above',
    howToAvail: 'Show your Aadhaar-linked senior card at the bus counter',
    verificationDocType: 'Aadhaar card / Senior Citizen ID',
  ),
  Benefit(
    id: 'default-rail-1',
    category: BenefitCategory.railway,
    title: 'Railway fare concession up to 40%',
    discountDescription: '40% off in most classes for men, 50% for women (60+)',
    eligibility: '60+ with confirmed senior quota in IRCTC booking',
    howToAvail: 'IRCTC senior citizen quota when booking your ticket',
    verificationDocType: 'Age proof (Aadhaar / Passport / Driving licence)',
  ),
  Benefit(
    id: 'default-rail-2',
    category: BenefitCategory.railway,
    title: 'Priority ticket-counter assistance',
    discountDescription: 'Dedicated / priority queue at railway booking counters',
    eligibility: 'Senior citizens at major stations',
    howToAvail: 'Show your ID at the counter and ask for the senior queue',
    verificationDocType: 'Any Government photo ID',
  ),
  Benefit(
    id: 'default-temple-1',
    category: BenefitCategory.temple,
    title: 'Priority darshan at major temples',
    discountDescription: 'Senior darshan queue with reduced waiting time',
    eligibility: '60+ with Age-proof document',
    howToAvail: 'Register at the temple senior-citizen help desk on arrival',
    verificationDocType: 'Aadhaar / PAN card',
  ),
  Benefit(
    id: 'default-hospital-1',
    category: BenefitCategory.hospital,
    title: 'Free OPD consultation at government hospitals',
    discountDescription: 'Free outpatient consultation at state-run hospitals',
    eligibility: 'Senior citizens across state hospitals',
    howToAvail: 'Carry your senior ID to the OPD registration desk',
    verificationDocType: 'Aadhaar card',
  ),
  Benefit(
    id: 'default-hospital-2',
    category: BenefitCategory.hospital,
    title: '50% discount on diagnostic tests',
    discountDescription: 'Half-price lab tests at government diagnostic centres',
    eligibility: '60+ at state-authorised diagnostic centres',
    howToAvail: 'Mention your senior age at billing with valid ID',
    verificationDocType: 'Aadhaar / Senior Citizen ID',
  ),
  Benefit(
    id: 'default-hospital-3',
    category: BenefitCategory.hospital,
    title: 'Separate senior outpatient counters',
    discountDescription: 'Dedicated counters for registration & medicines',
    eligibility: 'All senior citizens at large hospitals',
    howToAvail: 'Use the marked senior desks to skip long queues',
    verificationDocType: 'Any photo ID',
  ),
  Benefit(
    id: 'default-temple-2',
    category: BenefitCategory.temple,
    title: 'Wheelchair & limb support assistance',
    discountDescription: 'Complimentary wheelchair / walker support at shrines',
    eligibility: 'Seniors who need mobility support',
    howToAvail: 'Request assistance at the temple help desk',
    verificationDocType: 'Not required',
  ),
];
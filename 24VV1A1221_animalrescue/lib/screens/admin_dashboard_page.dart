import 'package:flutter/material.dart';
import 'package:animalrescue/models/animal_listing.dart';
import 'package:animalrescue/models/rescue_pet.dart';
import 'package:animalrescue/theme/app_colors.dart';
import 'package:animalrescue/widgets/rescue_widgets.dart';

class AdminDashboardPage extends StatefulWidget {
  const AdminDashboardPage({
    required this.listings,
    required this.onReview,
    super.key,
  });

  final List<AnimalListing> listings;
  final Future<void> Function(String listingId, ListingStatus status) onReview;

  @override
  State<AdminDashboardPage> createState() => _AdminDashboardPageState();
}

class _AdminDashboardPageState extends State<AdminDashboardPage> {
  Future<void> _review(String listingId, ListingStatus status) async {
    try {
      await widget.onReview(listingId, status);
      if (mounted) setState(() {});
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not update this listing: $error')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final pending = widget.listings
        .where((listing) => listing.status == ListingStatus.pending)
        .toList();
    final approved = widget.listings
        .where((listing) => listing.status == ListingStatus.approved)
        .length;
    final rejected = widget.listings
        .where((listing) => listing.status == ListingStatus.rejected)
        .length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Admin dashboard'),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 16),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: const Color(0xFFFFE9CF),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Text(
              'DEMO',
              style: TextStyle(
                color: Color(0xFF845412),
                fontSize: 11,
                fontWeight: FontWeight.w800,
                letterSpacing: .5,
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
          children: [
            const Text(
              'Rescue overview',
              style: TextStyle(
                color: appInk,
                fontSize: 26,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 5),
            const Text(
              'Review animal submissions and manage adoption listings.',
              style: TextStyle(color: appMuted),
            ),
            const SizedBox(height: 18),
            const _DemoNotice(),
            const SizedBox(height: 17),
            Row(
              children: [
                Expanded(
                  child: _AdminStatCard(
                    label: 'Total listings',
                    value: '${widget.listings.length}',
                    icon: Icons.pets_outlined,
                    color: const Color(0xFFE6EFE5),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _AdminStatCard(
                    label: 'Needs review',
                    value: '${pending.length}',
                    icon: Icons.pending_actions,
                    color: const Color(0xFFFFE9CF),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: _AdminStatCard(
                    label: 'Approved',
                    value: '$approved',
                    icon: Icons.check_circle_outline,
                    color: const Color(0xFFE4EFEA),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _AdminStatCard(
                    label: 'Declined',
                    value: '$rejected',
                    icon: Icons.cancel_outlined,
                    color: const Color(0xFFF7E9E5),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 25),
            SectionTitle('Pending submissions (${pending.length})'),
            const SizedBox(height: 11),
            if (pending.isEmpty)
              const EmptyState(
                icon: Icons.task_alt,
                title: 'All caught up',
                message: 'New animal submissions will appear here for review.',
              )
            else
              ...pending.map(
                (listing) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _SubmissionCard(
                    listing: listing,
                    onApprove: () =>
                        _review(listing.pet.id, ListingStatus.approved),
                    onReject: () =>
                        _review(listing.pet.id, ListingStatus.rejected),
                  ),
                ),
              ),
            const SizedBox(height: 17),
            SectionTitle('Reviewed (${approved + rejected})'),
            const SizedBox(height: 11),
            ...widget.listings
                .where((listing) => listing.status != ListingStatus.pending)
                .map(
                  (listing) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _ReviewedListing(listing: listing),
                  ),
                ),
            if (approved + rejected == 0)
              const Text(
                'Approved and declined listings will appear here.',
                style: TextStyle(color: appMuted, fontSize: 13),
              ),
          ],
        ),
      ),
    );
  }
}

class _DemoNotice extends StatelessWidget {
  const _DemoNotice();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF3DF),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFF0D7AE)),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline, color: Color(0xFF845412), size: 20),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'Demo admin panel only. Production access needs authenticated admin roles and a secure backend.',
              style: TextStyle(
                color: Color(0xFF704B1D),
                height: 1.4,
                fontSize: 12,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AdminStatCard extends StatelessWidget {
  const _AdminStatCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(17),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 17,
            backgroundColor: color,
            child: Icon(icon, size: 18, color: appForest),
          ),
          const SizedBox(height: 11),
          Text(
            value,
            style: const TextStyle(
              color: appInk,
              fontSize: 24,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 2),
          Text(label, style: const TextStyle(color: appMuted, fontSize: 12)),
        ],
      ),
    );
  }
}

class _SubmissionCard extends StatelessWidget {
  const _SubmissionCard({
    required this.listing,
    required this.onApprove,
    required this.onReject,
  });

  final AnimalListing listing;
  final VoidCallback onApprove;
  final VoidCallback onReject;

  @override
  Widget build(BuildContext context) {
    final pet = listing.pet;
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(13),
                child: SizedBox(
                  width: 76,
                  height: 76,
                  child: pet.imageBytes != null
                      ? Image.memory(
                          pet.imageBytes!,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) =>
                              _PetImageFallback(pet: pet),
                        )
                      : pet.imageUrl.isNotEmpty
                      ? Image.network(
                          pet.imageUrl,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) =>
                              _PetImageFallback(pet: pet),
                        )
                      : _PetImageFallback(pet: pet),
                ),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      pet.name,
                      style: const TextStyle(
                        color: appInk,
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${pet.breed} · ${pet.age}',
                      style: const TextStyle(color: appMuted, fontSize: 12),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Submitted by ${listing.submittedBy}',
                      style: const TextStyle(color: appMuted, fontSize: 11),
                    ),
                  ],
                ),
              ),
              const _StatusChip(status: ListingStatus.pending),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'Found: ${pet.location}   •   ${pet.weightKg} kg',
            style: const TextStyle(color: appMuted, fontSize: 12),
          ),
          const SizedBox(height: 4),
          Text(
            'Condition: ${pet.condition}',
            style: const TextStyle(color: appMuted, fontSize: 12),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  key: Key('reject-${pet.id}'),
                  onPressed: onReject,
                  icon: const Icon(Icons.close, size: 18),
                  label: const Text('Decline'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFFAD5149),
                    side: const BorderSide(color: Color(0xFFEAD8D5)),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton.icon(
                  key: Key('approve-${pet.id}'),
                  onPressed: onApprove,
                  icon: const Icon(Icons.check, size: 18),
                  label: const Text('Approve'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ReviewedListing extends StatelessWidget {
  const _ReviewedListing({required this.listing});

  final AnimalListing listing;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
      ),
      child: Row(
        children: [
          Icon(
            listing.status == ListingStatus.approved
                ? Icons.check_circle_outline
                : Icons.cancel_outlined,
            color: listing.status == ListingStatus.approved
                ? appForest
                : const Color(0xFFAD5149),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Text(
              '${listing.pet.name} · ${listing.pet.breed}',
              style: const TextStyle(
                color: appInk,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          _StatusChip(status: listing.status),
        ],
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.status});

  final ListingStatus status;

  @override
  Widget build(BuildContext context) {
    final color = switch (status) {
      ListingStatus.pending => const Color(0xFF845412),
      ListingStatus.approved => appForest,
      ListingStatus.rejected => const Color(0xFFAD5149),
    };
    final label = switch (status) {
      ListingStatus.pending => 'Pending',
      ListingStatus.approved => 'Approved',
      ListingStatus.rejected => 'Declined',
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .1),
        borderRadius: BorderRadius.circular(30),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _PetImageFallback extends StatelessWidget {
  const _PetImageFallback({required this.pet});

  final RescuePet pet;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: pet.background,
      child: Center(
        child: Text(pet.emoji, style: const TextStyle(fontSize: 37)),
      ),
    );
  }
}

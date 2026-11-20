
import "package:flutter/material.dart";
import "package:provider/provider.dart";

import "../../models/match_card.dart";
import "../../providers/networking_provider.dart";
import "package:wowyou_event/theme/app_colors.dart";

class AttendeeProfileScreen extends StatefulWidget {
  final MatchCard attendee;
  final String eventId;

  const AttendeeProfileScreen({
    super.key,
    required this.attendee,
    required this.eventId,
  });

  @override
  State<AttendeeProfileScreen> createState() =>
      _AttendeeProfileScreenState();
}

class _AttendeeProfileScreenState
    extends State<AttendeeProfileScreen> {
  bool _isSendingRequest = false;
  bool _requestSent = false;

  Future<void> _sendConnectionRequest() async {
    if (_isSendingRequest || _requestSent) return;

    setState(() {
      _isSendingRequest = true;
    });

    try {
      final success = await context
          .read<NetworkingProvider>()
          .sendRequest(
            receiverId: widget.attendee.userId,
            eventId: widget.eventId,
          );

      if (!mounted) return;

      if (success) {
        setState(() {
          _requestSent = true;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Connection request sent successfully."),
            behavior: SnackBarBehavior.floating,
          ),
        );
      } else {
        final error = context
            .read<NetworkingProvider>()
            .errorMessage;

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              error ?? "Unable to send connection request. Please try again.",
            ),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (_) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Something went wrong. Please try again."),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSendingRequest = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final attendee = widget.attendee;

    final initials = attendee.firstName.isNotEmpty
        ? attendee.firstName[0].toUpperCase()
        : "?";

    final hasAvatar = attendee.avatar != null &&
        attendee.avatar!.trim().isNotEmpty;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        foregroundColor: AppColors.text,
        title: const Text(
          "Attendee Profile",
          style: TextStyle(
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Center(
            child: CircleAvatar(
              radius: 55,
              backgroundColor: AppColors.primary,
              backgroundImage: hasAvatar
                  ? NetworkImage(attendee.avatar!)
                  : null,
              child: !hasAvatar
                  ? Text(
                      initials,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 34,
                      ),
                    )
                  : null,
            ),
          ),

          const SizedBox(height: 24),

          Center(
            child: Text(
              attendee.fullName,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.text,
                fontSize: 28,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),

          if (attendee.profession != null &&
              attendee.profession!.trim().isNotEmpty)
            Center(
              child: Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  attendee.profession!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 18,
                  ),
                ),
              ),
            ),

          if (attendee.company != null &&
              attendee.company!.trim().isNotEmpty)
            Center(
              child: Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  attendee.company!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ),

          const SizedBox(height: 32),

          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppColors.card,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: AppColors.border,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(
                      Icons.auto_awesome,
                      color: AppColors.primary,
                    ),
                    SizedBox(width: 10),
                    Text(
                      "AI Insight",
                      style: TextStyle(
                        color: AppColors.text,
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Text(
                  attendee.explanation ??
                      "No AI insight available.",
                  style: const TextStyle(
                    height: 1.7,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),

          if (attendee.reasons.isNotEmpty) ...[
            const SizedBox(height: 24),
            const Text(
              "Why You're a Match",
              style: TextStyle(
                color: AppColors.text,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: attendee.reasons
                  .map(
                    (reason) => Chip(
                      backgroundColor: AppColors.surface,
                      side: const BorderSide(
                        color: AppColors.border,
                      ),
                      label: Text(
                        reason.message,
                        style: const TextStyle(
                          color: AppColors.text,
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ],

          const SizedBox(height: 40),

          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _isSendingRequest || _requestSent
                  ? null
                  : _sendConnectionRequest,
              icon: _isSendingRequest
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : Icon(
                      _requestSent
                          ? Icons.check_circle_outline
                          : Icons.person_add_alt_1,
                    ),
              label: Text(
                _isSendingRequest
                    ? "Sending Request..."
                    : _requestSent
                        ? "Request Sent"
                        : "Connect",
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                disabledBackgroundColor:
                    AppColors.primary.withValues(alpha: 0.65),
                foregroundColor: Colors.white,
                disabledForegroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  vertical: 18,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

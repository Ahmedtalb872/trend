import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/colors.dart';
import '../../core/supabase/auth_exception.dart';
import '../../core/supabase/auth_repository.dart';
import '../../core/services/whatsapp_support.dart';
import '../../providers/app_state_provider.dart';
import '../captain/captain_home_screen.dart';
import '../profile/captain_edit_info_screen.dart';
import 'permissions_screen.dart';
import 'splash_screen.dart';

/// Shown after registration (and on every login) while a captain's account
/// is not yet approved by an admin. There is deliberately no way to skip
/// past this screen into the app - only a status refresh, editing info
/// (personal/vehicle/documents, all in one place), a WhatsApp contact
/// button for delays, and logout. Approval/rejection happens from the
/// admin panel, which flips `captains.status` and (on rejection) fills
/// `captains.rejection_reason` with the reason shown here.
class PendingReviewScreen extends StatefulWidget {
  final String? warning;
  const PendingReviewScreen({super.key, this.warning});

  @override
  State<PendingReviewScreen> createState() => _PendingReviewScreenState();
}

class _PendingReviewScreenState extends State<PendingReviewScreen> {
  final _authRepository = AuthRepository();
  bool _isChecking = false;
  bool _isRejected = false;
  String? _rejectionReason;

  @override
  void initState() {
    super.initState();
    _checkStatus(silent: true);
    if (widget.warning != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              widget.warning!,
              style: const TextStyle(fontFamily: 'El Messiri'),
            ),
            backgroundColor: AppColors.error,
            duration: const Duration(seconds: 5),
          ),
        );
      });
    }
  }

  Future<void> _checkStatus({bool silent = false}) async {
    setState(() => _isChecking = true);
    try {
      final userId = _authRepository.currentUser?.id;
      if (userId == null) return;
      final captain = await _authRepository.getCaptain(userId);
      final status = captain['status'] as String?;
      final approved = status == 'approved';

      if (!mounted) return;
      if (approved) {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(
            builder: (context) =>
                const PermissionsScreen(destination: CaptainHomeScreen()),
          ),
          (route) => false,
        );
        return;
      }

      setState(() {
        _isRejected = status == 'rejected';
        _rejectionReason = _isRejected
            ? captain['rejection_reason'] as String?
            : null;
      });
      if (!silent) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _isRejected
                  ? 'طلبك مرفوض حاليًا، راجع ملاحظة الإدارة أدناه.'
                  : 'لا يزال طلبك قيد المراجعة، حاول مرة أخرى لاحقًا.',
              style: const TextStyle(fontFamily: 'El Messiri'),
            ),
          ),
        );
      }
    } on AppAuthException catch (e) {
      if (!mounted || silent) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.message, style: const TextStyle(fontFamily: 'El Messiri')),
          backgroundColor: AppColors.error,
        ),
      );
    } finally {
      if (mounted) setState(() => _isChecking = false);
    }
  }

  Future<void> _logout() async {
    await _authRepository.signOut();
    if (!mounted) return;
    Provider.of<AppStateProvider>(context, listen: false).logout();
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (context) => const SplashScreen()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final statusColor = _isRejected ? AppColors.error : AppColors.warning;
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 32, 20, 24),
          child: Column(
            children: [
              Container(
                width: 112,
                height: 112,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      statusColor.withOpacity(0.18),
                      statusColor.withOpacity(0.04),
                    ],
                  ),
                ),
                child: Center(
                  child: Container(
                    width: 84,
                    height: 84,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white,
                      boxShadow: [
                        BoxShadow(
                          color: statusColor.withOpacity(0.25),
                          blurRadius: 18,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Icon(
                      _isRejected
                          ? Icons.error_outline_rounded
                          : Icons.hourglass_top_rounded,
                      color: statusColor,
                      size: 42,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Text(
                _isRejected ? 'طلبك مرفوض حاليًا' : 'جاري تأكيد حسابك',
                style: const TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.bold,
                  color: AppColors.darkText,
                  fontFamily: 'El Messiri',
                ),
              ),
              const SizedBox(height: 8),
              Text(
                _isRejected
                    ? 'راجع ملاحظة الإدارة أدناه، صحّح المشكلة، ثم اطلب تحديث الحالة.'
                    : 'فريقنا يراجع بياناتك ومستنداتك الآن. ستتمكن من الدخول للتطبيق فور تفعيل حسابك من الإدارة.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 13.5,
                  color: AppColors.secondaryText,
                  fontFamily: 'El Messiri',
                  height: 1.5,
                ),
              ),
              if (!_isRejected) ...[
                const SizedBox(height: 22),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: AppColors.primary.withOpacity(0.2)),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.emoji_people_rounded,
                        color: AppColors.primaryDark,
                        size: 26,
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Text(
                          'نرحب بك كابتن بيننا! أنت على بعد خطوة من الانضمام لأسرة Trend Ride، أكمل ملفك معنا وترقب التفعيل.',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.bold,
                            color: AppColors.primaryDark,
                            fontFamily: 'El Messiri',
                            height: 1.4,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              if (_isRejected &&
                  _rejectionReason != null &&
                  _rejectionReason!.isNotEmpty) ...[
                const SizedBox(height: 18),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.error.withOpacity(0.06),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: AppColors.error.withOpacity(0.25)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: const [
                          Icon(Icons.info_outline_rounded,
                              color: AppColors.error, size: 18),
                          SizedBox(width: 6),
                          Text(
                            'ملاحظة الإدارة',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                              color: AppColors.error,
                              fontFamily: 'El Messiri',
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        _rejectionReason!,
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.darkText,
                          fontFamily: 'El Messiri',
                          height: 1.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton.icon(
                  onPressed: _isChecking ? null : _checkStatus,
                  style: ElevatedButton.styleFrom(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  icon: _isChecking
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.refresh_rounded),
                  label: const Text(
                    'تحديث الحالة',
                    style: TextStyle(fontFamily: 'El Messiri', fontWeight: FontWeight.bold),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: OutlinedButton.icon(
                  onPressed: () async {
                    await Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (context) => const CaptainEditInfoScreen(),
                      ),
                    );
                    _checkStatus(silent: true);
                  },
                  style: OutlinedButton.styleFrom(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    side: const BorderSide(color: AppColors.border),
                  ),
                  icon: const Icon(Icons.edit_rounded, color: AppColors.darkText),
                  label: const Text(
                    'تعديل المعلومات والمستندات',
                    style: TextStyle(fontFamily: 'El Messiri', color: AppColors.darkText, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: OutlinedButton.icon(
                  onPressed: () => WhatsAppSupport.contactSupport(
                    message: 'السلام عليكم، تأخر تفعيل حساب الكابتن الخاص بي.',
                  ),
                  style: OutlinedButton.styleFrom(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    side: const BorderSide(color: AppColors.success),
                    foregroundColor: AppColors.success,
                  ),
                  icon: const Icon(Icons.chat_rounded, color: AppColors.success),
                  label: const Text(
                    'تأخر التفعيل؟ تواصل معنا على واتساب',
                    style: TextStyle(fontFamily: 'El Messiri', color: AppColors.success, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              TextButton(
                onPressed: _logout,
                child: const Text(
                  'تسجيل الخروج',
                  style: TextStyle(fontFamily: 'El Messiri', color: AppColors.secondaryText),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

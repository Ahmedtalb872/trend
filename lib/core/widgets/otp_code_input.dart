import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../constants/colors.dart';

/// A row of single-digit boxes for entering an SMS verification code,
/// styled as soft/neumorphic "pressed into the surface" tiles (matching the
/// rest of this screen's look).
///
/// The boxes are display-only: one invisible TextField laid over them holds
/// the whole code. An earlier version used one TextField per box and moved
/// focus to the next box after each digit, but phone keyboards (and Flutter
/// web on mobile) don't reliably follow programmatic focus jumps - every
/// digit kept landing in the first box. A single field also gets paste and
/// the platform's SMS one-time-code suggestion for free.
class OtpCodeInput extends StatefulWidget {
  final int length;
  final ValueChanged<String> onChanged;
  final ValueChanged<String>? onCompleted;

  const OtpCodeInput({
    super.key,
    this.length = 6,
    required this.onChanged,
    this.onCompleted,
  });

  @override
  State<OtpCodeInput> createState() => OtpCodeInputState();
}

class OtpCodeInputState extends State<OtpCodeInput> {
  final _controller = TextEditingController();
  final _focusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  /// Clears the code and refocuses the input - used after a failed
  /// verification attempt so the captain can retype straight away.
  void clear() {
    _controller.clear();
    _focusNode.requestFocus();
    setState(() {});
    widget.onChanged('');
  }

  void _handleChanged(String value) {
    setState(() {});
    widget.onChanged(value);
    if (value.length == widget.length) {
      widget.onCompleted?.call(value);
    }
  }

  @override
  Widget build(BuildContext context) {
    final code = _controller.text;
    final activeIndex =
        _focusNode.hasFocus ? code.length.clamp(0, widget.length - 1) : -1;

    // Codes read left-to-right even inside the app's RTL layout.
    return Directionality(
      textDirection: TextDirection.ltr,
      child: SizedBox(
        height: 52,
        child: Stack(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: List.generate(widget.length, (index) {
                final digit = index < code.length ? code[index] : '';
                final highlighted = index == activeIndex || digit.isNotEmpty;
                return Container(
                  width: 44,
                  height: 52,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: const [
                      BoxShadow(
                        color: Colors.white,
                        offset: Offset(-3, -3),
                        blurRadius: 6,
                      ),
                      BoxShadow(
                        color: Color(0x33000000),
                        offset: Offset(3, 3),
                        blurRadius: 8,
                      ),
                    ],
                    border: Border.all(
                      color: highlighted ? AppColors.primary : Colors.transparent,
                      width: index == activeIndex ? 2 : 1.5,
                    ),
                  ),
                  child: Text(
                    digit,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: AppColors.darkText,
                      fontFamily: 'El Messiri',
                    ),
                  ),
                );
              }),
            ),
            // Invisible but still tappable: covering the boxes means a tap on
            // any box focuses this field directly (a real user gesture, which
            // mobile browsers require before they'll open the keyboard).
            Positioned.fill(
              child: Opacity(
                opacity: 0,
                alwaysIncludeSemantics: true,
                child: TextField(
                  controller: _controller,
                  focusNode: _focusNode,
                  autofocus: true,
                  keyboardType: TextInputType.number,
                  autofillHints: const [AutofillHints.oneTimeCode],
                  maxLength: widget.length,
                  showCursor: false,
                  enableInteractiveSelection: false,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: const InputDecoration(
                    counterText: '',
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.zero,
                  ),
                  onChanged: _handleChanged,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

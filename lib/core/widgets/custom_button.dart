import 'package:flutter/material.dart';
import '../../config/theme/colors.dart';

enum ButtonType { primary, secondary, outline, text, danger }

enum ButtonSize { small, medium, large }

class CustomButton extends StatelessWidget {
  final String text;
  final VoidCallback? onPressed;
  final ButtonType type;
  final ButtonSize size;
  final bool isLoading;
  final bool isFullWidth;
  final IconData? icon;
  final IconData? suffixIcon;
  final bool disabled;
  final EdgeInsets? padding;
  final double? borderRadius;

  const CustomButton({
    super.key,
    required this.text,
    required this.onPressed,
    this.type = ButtonType.primary,
    this.size = ButtonSize.medium,
    this.isLoading = false,
    this.isFullWidth = true,
    this.icon,
    this.suffixIcon,
    this.disabled = false,
    this.padding,
    this.borderRadius,
  });

  @override
  Widget build(BuildContext context) {
    final buttonPadding = padding ?? _getPadding();
    final radius = borderRadius ?? 12.0;

    Widget buttonChild = Row(
      mainAxisSize: isFullWidth ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (isLoading)
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: SizedBox(
              width: _getLoadingSize(),
              height: _getLoadingSize(),
              child: CircularProgressIndicator(
                strokeWidth: 2,
                valueColor: AlwaysStoppedAnimation<Color>(_getLoadingColor()),
              ),
            ),
          )
        else if (icon != null)
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: Icon(icon, size: _getIconSize()),
          ),
        Text(text, style: _getTextStyle()),
        if (suffixIcon != null && !isLoading)
          Padding(
            padding: const EdgeInsets.only(left: 8),
            child: Icon(suffixIcon, size: _getIconSize()),
          ),
      ],
    );

    switch (type) {
      case ButtonType.primary:
        return _buildGradientButton(buttonChild, buttonPadding, radius);
      case ButtonType.secondary:
        return _buildSecondaryButton(buttonChild, buttonPadding, radius);
      case ButtonType.outline:
        return _buildOutlineButton(buttonChild, buttonPadding, radius);
      case ButtonType.text:
        return _buildTextButton(buttonChild, buttonPadding);
      case ButtonType.danger:
        return _buildDangerButton(buttonChild, buttonPadding, radius);
    }
  }

  Widget _buildGradientButton(Widget child, EdgeInsets padding, double radius) {
    return Container(
      width: isFullWidth ? double.infinity : null,
      decoration: BoxDecoration(
        gradient: disabled || isLoading
            ? const LinearGradient(colors: [Colors.grey, Colors.grey])
            : AppColors.primaryGradient,
        borderRadius: BorderRadius.circular(radius),
        boxShadow: disabled || isLoading
            ? null
            : [
                BoxShadow(
                  color: AppColors.primary.withOpacity(0.3),
                  blurRadius: 8,
                  offset: const Offset(0, 4),
                ),
              ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: disabled || isLoading ? null : onPressed,
          borderRadius: BorderRadius.circular(radius),
          child: Padding(
            padding: padding,
            child: child,
          ),
        ),
      ),
    );
  }

  Widget _buildSecondaryButton(Widget child, EdgeInsets padding, double radius) {
    return Container(
      width: isFullWidth ? double.infinity : null,
      decoration: BoxDecoration(
        color: disabled || isLoading
            ? Colors.grey.shade200
            : AppColors.primaryLight.withOpacity(0.15),
        borderRadius: BorderRadius.circular(radius),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: disabled || isLoading ? null : onPressed,
          borderRadius: BorderRadius.circular(radius),
          child: Padding(
            padding: padding,
            child: child,
          ),
        ),
      ),
    );
  }

  Widget _buildOutlineButton(Widget child, EdgeInsets padding, double radius) {
    return Container(
      width: isFullWidth ? double.infinity : null,
      decoration: BoxDecoration(
        border: Border.all(
          color: disabled || isLoading ? Colors.grey : AppColors.primary,
          width: 1.5,
        ),
        borderRadius: BorderRadius.circular(radius),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: disabled || isLoading ? null : onPressed,
          borderRadius: BorderRadius.circular(radius),
          child: Padding(
            padding: padding,
            child: child,
          ),
        ),
      ),
    );
  }

  Widget _buildTextButton(Widget child, EdgeInsets padding) {
    return TextButton(
      onPressed: disabled || isLoading ? null : onPressed,
      style: TextButton.styleFrom(
        padding: padding,
      ),
      child: child,
    );
  }

  Widget _buildDangerButton(Widget child, EdgeInsets padding, double radius) {
    return Container(
      width: isFullWidth ? double.infinity : null,
      decoration: BoxDecoration(
        color: disabled || isLoading ? Colors.grey : AppColors.error,
        borderRadius: BorderRadius.circular(radius),
        boxShadow: disabled || isLoading
            ? null
            : [
                BoxShadow(
                  color: AppColors.error.withOpacity(0.3),
                  blurRadius: 8,
                  offset: const Offset(0, 4),
                ),
              ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: disabled || isLoading ? null : onPressed,
          borderRadius: BorderRadius.circular(radius),
          child: Padding(
            padding: padding,
            child: child,
          ),
        ),
      ),
    );
  }

  EdgeInsets _getPadding() {
    switch (size) {
      case ButtonSize.small:
        return const EdgeInsets.symmetric(horizontal: 16, vertical: 10);
      case ButtonSize.medium:
        return const EdgeInsets.symmetric(horizontal: 24, vertical: 14);
      case ButtonSize.large:
        return const EdgeInsets.symmetric(horizontal: 32, vertical: 18);
    }
  }

  TextStyle _getTextStyle() {
    final baseColor = _getTextColor();
    switch (size) {
      case ButtonSize.small:
        return TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: baseColor,
        );
      case ButtonSize.medium:
        return TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w600,
          color: baseColor,
        );
      case ButtonSize.large:
        return TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w600,
          color: baseColor,
        );
    }
  }

  Color _getTextColor() {
    if (disabled) return Colors.grey;
    switch (type) {
      case ButtonType.primary:
      case ButtonType.danger:
        return Colors.white;
      case ButtonType.secondary:
      case ButtonType.outline:
      case ButtonType.text:
        return AppColors.primary;
    }
  }

  double _getIconSize() {
    switch (size) {
      case ButtonSize.small:
        return 16;
      case ButtonSize.medium:
        return 20;
      case ButtonSize.large:
        return 24;
    }
  }

  double _getLoadingSize() {
    switch (size) {
      case ButtonSize.small:
        return 14;
      case ButtonSize.medium:
        return 18;
      case ButtonSize.large:
        return 22;
    }
  }

  Color _getLoadingColor() {
    switch (type) {
      case ButtonType.primary:
      case ButtonType.danger:
        return Colors.white;
      case ButtonType.secondary:
      case ButtonType.outline:
      case ButtonType.text:
        return AppColors.primary;
    }
  }
}

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../share/share_code.dart';
import '../share/share_session.dart';
import '../theme.dart';
import 'controls.dart';

/// Host or join a shared screen, and show the live session once connected.
class SharePanel extends StatefulWidget {
  const SharePanel({super.key, required this.session});

  final ShareSession session;

  @override
  State<SharePanel> createState() => _SharePanelState();
}

class _SharePanelState extends State<SharePanel> {
  final TextEditingController _codeController = TextEditingController();
  bool _joining = false;

  ShareSession get session => widget.session;

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: session,
      builder: (BuildContext context, _) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            const SectionLabel('Share'),
            const SizedBox(height: 8),
            _body(),
          ],
        );
      },
    );
  }

  Widget _body() {
    if (!session.isSupported) {
      return const _ShareCard(
        child: Text(
          'Open this app in a browser to share the screen with someone else.',
          style: TextStyle(
            color: FretboardColors.textSecondary,
            fontSize: 13,
            height: 1.35,
          ),
        ),
      );
    }

    switch (session.status) {
      case ShareStatus.hosting:
        return _ShareCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              const Text(
                'Give this code to the other person',
                style: TextStyle(
                  color: FretboardColors.textSecondary,
                  fontSize: 12.5,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                session.code ?? '',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: FretboardColors.root,
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 4,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Waiting for them to join…',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: FretboardColors.textMuted,
                  fontSize: 12.5,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: <Widget>[
                  Expanded(
                    child: _ShareButton(label: 'Copy code', onTap: _copyCode),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _ShareButton(
                      label: 'Cancel',
                      onTap: session.disconnect,
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      case ShareStatus.joining:
        return const _ShareCard(
          child: Text(
            'Connecting…',
            style: TextStyle(
              color: FretboardColors.textSecondary,
              fontSize: 13,
            ),
          ),
        );
      case ShareStatus.connected:
        return _ShareCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Text(
                'Sharing  ·  ${session.code}',
                style: const TextStyle(
                  color: FretboardColors.accent,
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Both screens stay in sync.',
                style: TextStyle(
                  color: FretboardColors.textMuted,
                  fontSize: 12.5,
                ),
              ),
              const SizedBox(height: 10),
              _ShareButton(label: 'Stop sharing', onTap: session.disconnect),
            ],
          ),
        );
      case ShareStatus.error:
      case ShareStatus.idle:
        if (_joining) return _joinForm();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            if (session.status == ShareStatus.error && session.error != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  session.error!,
                  style: const TextStyle(
                    color: FretboardColors.bass,
                    fontSize: 12.5,
                  ),
                ),
              ),
            Row(
              children: <Widget>[
                Expanded(
                  child: _ShareButton(
                    label: 'Share screen',
                    filled: true,
                    onTap: _startHosting,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _ShareButton(
                    label: 'Join',
                    onTap: () => setState(() => _joining = true),
                  ),
                ),
              ],
            ),
          ],
        );
    }
  }

  Widget _joinForm() {
    return _ShareCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          TextField(
            controller: _codeController,
            textCapitalization: TextCapitalization.characters,
            maxLength: shareCodeLength,
            style: const TextStyle(
              color: FretboardColors.textPrimary,
              fontWeight: FontWeight.w700,
              letterSpacing: 3,
            ),
            decoration: const InputDecoration(
              hintText: 'CODE',
              counterText: '',
              hintStyle: TextStyle(
                color: FretboardColors.textMuted,
                letterSpacing: 3,
              ),
              enabledBorder: UnderlineInputBorder(
                borderSide: BorderSide(color: FretboardColors.border),
              ),
              focusedBorder: UnderlineInputBorder(
                borderSide: BorderSide(color: FretboardColors.accent),
              ),
            ),
            onSubmitted: (_) => _join(),
          ),
          if (session.status == ShareStatus.error &&
              session.error != null) ...<Widget>[
            const SizedBox(height: 8),
            Text(
              session.error!,
              style: const TextStyle(
                color: FretboardColors.bass,
                fontSize: 12.5,
              ),
            ),
          ],
          const SizedBox(height: 10),
          Row(
            children: <Widget>[
              Expanded(
                child: _ShareButton(
                  label: 'Connect',
                  filled: true,
                  onTap: _join,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _ShareButton(
                  label: 'Cancel',
                  onTap: () {
                    session.disconnect();
                    setState(() => _joining = false);
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _startHosting() async {
    setState(() => _joining = false);
    try {
      await session.startHosting();
    } catch (_) {
      // The session already stores the error for the panel to show.
    }
  }

  Future<void> _join() async {
    try {
      await session.join(_codeController.text);
      if (mounted) setState(() => _joining = false);
    } catch (_) {
      if (mounted) setState(() => _joining = true);
    }
  }

  Future<void> _copyCode() async {
    final String? code = session.code;
    if (code == null) return;
    await Clipboard.setData(ClipboardData(text: code));
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Share code copied')));
  }
}

class _ShareCard extends StatelessWidget {
  const _ShareCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: FretboardColors.surfaceRaised,
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: FretboardColors.border),
      ),
      child: child,
    );
  }
}

class _ShareButton extends StatelessWidget {
  const _ShareButton({
    required this.label,
    required this.onTap,
    this.filled = false,
  });

  final String label;
  final VoidCallback onTap;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: filled ? FretboardColors.accent : FretboardColors.surface,
      borderRadius: BorderRadius.circular(9),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(9),
        child: Container(
          height: 36,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(9),
            border: Border.all(
              color: filled ? FretboardColors.accent : FretboardColors.border,
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: filled
                  ? FretboardColors.accentDark
                  : FretboardColors.textPrimary,
              fontWeight: FontWeight.w700,
              fontSize: 13,
            ),
          ),
        ),
      ),
    );
  }
}

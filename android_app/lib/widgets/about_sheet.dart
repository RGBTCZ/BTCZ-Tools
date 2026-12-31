import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../config/config.dart';
import '../core/i18n.dart';
import '../core/theme.dart';

void showAboutSheet(BuildContext context) {
  final repoUrl = 'https://github.com/$kGithubRepo';
  showModalBottomSheet(
    context: context,
    backgroundColor: C.card,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
    ),
    builder: (ctx) => Padding(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                  color: C.border, borderRadius: BorderRadius.circular(2)),
            ),
          ),
          const SizedBox(height: 20),
          Row(children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.asset('assets/logo.png', width: 52, height: 52),
            ),
            const SizedBox(width: 14),
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('BTCZ Tools',
                  style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: C.text)),
              const SizedBox(height: 2),
              Text('v$kAppVersion',
                  style: const TextStyle(
                      color: C.accent, fontWeight: FontWeight.w700)),
            ]),
          ]),
          const SizedBox(height: 16),
          Text(t('about.tagline'),
              style: const TextStyle(color: C.text, height: 1.4)),
          const SizedBox(height: 16),
          _line(Icons.cloud_outlined, t('about.sources')),
          const SizedBox(height: 10),
          _line(Icons.lock_outline, t('about.privacy')),
          const SizedBox(height: 18),
          InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () {
              Clipboard.setData(ClipboardData(text: repoUrl));
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(t('about.copied'))));
            },
            child: Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: C.cardHi,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: C.border),
              ),
              child: Row(children: [
                const Icon(Icons.code, size: 18, color: C.muted),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(t('about.source'),
                            style: const TextStyle(
                                color: C.text,
                                fontWeight: FontWeight.w600,
                                fontSize: 13)),
                        Text(repoUrl,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style:
                                const TextStyle(color: C.muted, fontSize: 11)),
                      ]),
                ),
                const Icon(Icons.copy, size: 16, color: C.muted),
              ]),
            ),
          ),
          const SizedBox(height: 16),
          Center(
            child: Text(t('about.license'),
                style: const TextStyle(color: C.muted, fontSize: 11.5)),
          ),
        ],
      ),
    ),
  );
}

Widget _line(IconData icon, String text) => Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 16, color: C.accentDark),
        const SizedBox(width: 10),
        Expanded(
          child: Text(text,
              style: const TextStyle(
                  color: C.muted, fontSize: 12.5, height: 1.35)),
        ),
      ],
    );

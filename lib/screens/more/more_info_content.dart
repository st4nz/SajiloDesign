part of '../more_screen.dart';

const List<(String, String)> _helpAndFeedbackSections = [
  (
    'Getting started',
    '• Start from a template or quick size on Home (Instagram Post, Story, Poster, Presentation, YouTube Thumbnail, or Custom).\n• Tap the center + button on the bottom bar to pick a photo or video straight from your Camera roll.\n• Use Templates to browse by category (News, Sports, Marriage Invitation, Birthdays, Resume, Festivals) or search in English and Nepali.\n• All saved designs live in Library, along with Saved templates and imported My templates.',
  ),
  (
    'Editing shortcuts',
    '• Tap the empty canvas to change background color/photo, add or duplicate a page, or select everything.\n• Double-tap any text layer to edit inline, or double-tap/use the bottom bar for Font, Size, Style, Effects, and curved text.\n• Long-press to multi-select elements, group them, or align and tidy up spacing.\n• Swipe horizontally past the last page to add a new blank page; tap the page count pill (e.g., 1/2) or pinch down to open the Pages overview.',
  ),
  (
    'Photos, fonts & Brand kit',
    '• Select an image to access Replace, Adjust, Remove BG (offline U²-Net-P), Pixel eraser, Filters, Crop, Flip, Style, Corners, Shadow, and Colors.\n• Background removal runs offline on your phone — no upload needed. If a device lacks Google Play services for LiteRT, the editor will let you know.\n• Import your own .ttf fonts under More → My fonts and manage reusable palettes, typography, logos, and graphics under More → Brand kit.',
  ),
  (
    'Saving, version history & exporting',
    '• Drafts auto-save locally on your phone as you work — no account or internet required.\n• Open the editor ••• menu for Version history, Find and replace text, Resize, Mode (Editing / Viewing preview), and Rulers & guides.\n• Tap the quick Download icon for a fast PNG, or Export to share directly to installed apps or save as PNG (with optional transparency), JPG, SVG, or multi-page PDF (with Digital/Print presets, optional crop marks & bleed, and compression).',
  ),
  (
    'Recovering deleted work',
    'Deleted drafts move to More → Trash instead of disappearing right away. Open any card menu inside Trash to restore it back to Library or delete it permanently.',
  ),
  (
    'Troubleshooting',
    '• Photos or videos not showing in Camera roll: make sure media access is allowed in Android Settings → Apps → SajiloDesign → Permissions.\n• Export or share fails: verify you have free storage space and try lowering export Size (e.g., 1×).\n• Elements photo search returns no results: online search uses Wikipedia, Wikimedia Commons, and Openverse, so check your internet connection and retry.',
  ),
  (
    'Updates & offline use',
    'SajiloDesign works offline for designing and exporting. To check manually for a new release, open More → About → Check for updates.',
  ),
  (
    'Contact the developer',
    'Need help, spotted a bug, or have a feature idea? Reach out directly:\n\n• Email: st4nzz@proton.me\n• GitHub Issues: github.com/st4nz/SajiloDesign/issues\n\nWhen reporting a bug, it helps to include your app version (from More → About), Android version / phone model, and short steps to reproduce the issue (or a screenshot).',
  ),
];

const List<(String, String)> _privacyPolicySections = [
  (
    'Last updated & scope',
    'Last updated: January 1, 2027.\n\nThis Privacy Policy explains how SajiloDesign (package com.sajilodesign.app), an open-source, offline-first design application released under GPL-3.0-only, handles your data and device permissions. SajiloDesign is maintained without a backend server, cloud platform, or advertising network.',
  ),
  (
    'Summary — local-first, minimal anonymous telemetry',
    'SajiloDesign never sells, rents, or transmits your designs or personal data.\n\n• No accounts, sign-ups, or logins.\n• No advertising SDKs or personalized ads.\n• No usage analytics, screen replays, screenshots, tracing, or design telemetry.\n• No cloud sync or remote storage of your designs.\n• Optional opt-out anonymous telemetry (on by default, toggle under More → Preferences → Anonymous telemetry) sends only crash reports and anonymous session counts to Sentry.',
  ),
  (
    'Data stored locally on your device',
    'Everything you create or customize stays inside your device’s private app storage:\n\n• Designs & multi-page drafts (including layout, text, colors, and version history snapshots).\n• Brand Kits (brand names, color palettes, typography settings, logos, and voice notes).\n• Imported fonts (.ttf files stored locally in your fonts folder).\n• Photos, videos, mockups, and downloaded Elements media copied into your local uploads folder so drafts work offline.\n• Soft-deleted drafts kept in Trash until you restore or permanently delete them.\n• App preferences such as Light/Dark/System theme mode, recent searches, template favorites, and export/download settings.\n\nNone of this data is automatically sent off your device.',
  ),
  (
    'Network access',
    'SajiloDesign only connects to the internet for:\n\n1. In-app updater (GitHub Releases)\nThe app checks https://api.github.com/repos/st4nz/SajiloDesign/releases (network fetches throttled to once per hour; tapping "Later" snoozes prompts for 5 hours) to see if a newer APK exists. When you choose to update, the ABI-matched APK is downloaded from GitHub Releases directly to your device cache and handed to Android’s package installer.\n\n2. Elements photo search (Wikimedia & Openverse)\nOnly when you actively search for photos inside Elements, the app sends your search text to Wikipedia (en.wikipedia.org or ne.wikipedia.org for Devanagari queries), Wikimedia Commons (commons.wikimedia.org), and Openverse (api.openverse.org). When you select a photo, it is downloaded to local storage so your draft stays offline-readable.\n\n3. Anonymous crash reports & active user counts (Sentry)\nOfficial release builds include Sentry configured strictly in anonymous mode: sendDefaultPii is off, and tracing, profiling, replays, screenshots, view hierarchy, and breadcrumbs are all disabled. Only crash stack traces, basic app/OS version metadata, and anonymous session health counts are sent. No designs, text, photos, or account identifiers are ever included. Turn this off anytime under More → Preferences → Anonymous telemetry. Builds compiled without a Sentry DSN send nothing.\n\nWhen these requests occur, those external providers receive standard HTTP metadata (such as your IP address, User-Agent header, and requested URL) under their own privacy policies.',
  ),
  (
    'On-device processing & background removal',
    'Image editing, filters, color extraction, chart rendering, SVG/PDF export, and background removal all run locally on your phone.\n\nBackground removal uses a bundled U²-Net-P machine learning model executed offline via Google AI Edge’s LiteRT runtime (through Google Play services when available). Your images and cutout masks are not uploaded to any remote server for processing.',
  ),
  (
    'Android permissions & why we request them',
    '• INTERNET — Used solely for GitHub Releases update checks/downloads, Elements photo searches, and anonymous crash/session reporting (when enabled).\n• READ_MEDIA_IMAGES, READ_MEDIA_VIDEO, READ_MEDIA_VISUAL_USER_SELECTED, and READ_EXTERNAL_STORAGE (Android 12 and older) — Used solely to display photos and videos inside the in-app Camera roll picker when you choose media for a design.\n• WRITE_EXTERNAL_STORAGE (Android 9 and older) — Used solely to save exported designs to your device gallery.\n• REQUEST_INSTALL_PACKAGES — Used solely to let Android’s system installer open an update APK that you chose to download.\n• FOREGROUND_SERVICE, FOREGROUND_SERVICE_MEDIA_PROCESSING, and POST_NOTIFICATIONS — Used solely to finish MP4 video exports reliably in the background and display export progress notifications.\n\nSajiloDesign does not request location, contacts, microphone, camera capture beyond the system picker, SMS, call logs, or background tracking permissions.',
  ),
  (
    'Sharing, installed apps & incoming media',
    'When you tap Export / Share, Android lets SajiloDesign check whether supported social and messaging apps declared in the app manifest (such as WhatsApp, Instagram, Facebook, Telegram, Viber, Gmail, and others) are installed strictly so it can show relevant direct-share shortcuts on your phone. That list is never stored, logged, or transmitted.\n\nWhen you share a design, PDF, image, video, or template (.json) file to another app, SajiloDesign hands the file directly to that app or the Android system share sheet. From that point onward, the receiving app’s privacy policy applies.\n\nWhen you share an image or video into SajiloDesign from another app, the file is copied into local app storage so you can edit it offline.',
  ),
  (
    'Data retention & your control',
    'You remain in full control of all local data:\n\n• Drafts & Trash — Delete any draft to Trash, restore it, or permanently delete it under More → Trash.\n• Custom fonts — Remove imported fonts under More → My fonts.\n• Saved media — Delete uploaded or downloaded media under More → My uploads.\n• Brand Kits — Edit or delete kits, palettes, and logos under More → Brand kit.\n• Complete removal — Clearing SajiloDesign’s app storage in Android Settings or uninstalling the app permanently removes all local drafts, fonts, uploads, Trash, and preferences.\n\nFiles you explicitly exported to your phone’s Gallery or shared elsewhere remain in those locations until you delete them there.',
  ),
  (
    'Third-party services & open-source notices',
    'SajiloDesign includes no advertising or behavioral analytics libraries. External services involved are:\n\n• GitHub Releases (github.com) — app update checks and APK hosting.\n• Wikimedia Foundation (wikipedia.org / commons.wikimedia.org) — public photo search inside Elements.\n• Openverse (api.openverse.org) — openly licensed photo search inside Elements.\n• Sentry (sentry.io) — anonymous crash reporting and session counts (disable anytime in More → Preferences → Anonymous telemetry).\n• Google Play services (LiteRT runtime) — local on-device execution of the bundled background-removal model on supported Android devices.\n\nOpen-source software and asset licenses are documented in THIRD_PARTY_NOTICES.md in the repository.',
  ),
  (
    'Children’s privacy',
    'Because SajiloDesign requires no account and collects no personal information on developer servers, it does not knowingly collect personal data from children under 13 (or any other user). Parents and guardians should note that Elements photo search queries third-party public catalogs when a user searches online.',
  ),
  (
    'Changes to this policy',
    'We may update this Privacy Policy when new features, permissions, or third-party integrations are added. Any updates will be included directly inside the app and in the project repository with an updated "Last updated" date above.',
  ),
  (
    'Contact & source code verification',
    'Because SajiloDesign is open-source under GPL-3.0-only, anyone can inspect its code, permissions, and network calls directly at:\n\ngithub.com/st4nz/SajiloDesign\n\nFor privacy questions, bug reports, or security disclosures, open an issue at:\n\ngithub.com/st4nz/SajiloDesign/issues',
  ),
];

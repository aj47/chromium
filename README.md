# Chromium headless build fix (macOS)

This repo contains a small patch we applied locally to build Chromium's `headless_shell` on macOS with newer SDKs.

Change summary:
- In `src/content/browser/renderer_host/clipboard_host_impl_mac.mm`, guard usage of macOS 15.4+ NSPasteboard APIs with a compile-time SDK check and keep a safe runtime fallback.

Rationale:
- Some SDK/toolchain combos exposed compile errors for `NSPasteboardAccessBehavior` and related symbols unless the SDK version was checked at compile time in addition to `@available`.

How to apply in a Chromium checkout:
- Use this file path as reference and apply the same `#if defined(__MAC_OS_X_VERSION_MAX_ALLOWED) && (__MAC_OS_X_VERSION_MAX_ALLOWED >= 150400)` guards around the NSPasteboard access code, with a fallback to `kAllow` for older SDKs.

Note:
- This repo mirrors only the minimal files needed to communicate the fix, not the full Chromium source.


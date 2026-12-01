"""Capture portable iTerm2 settings or merge them into a local preferences export."""

import plistlib
import sys
from pathlib import Path


PORTABLE_KEYS = {
    "AppleAntiAliasingThreshold",
    "ApplePressAndHoldEnabled",
    "AppleScrollAnimationEnabled",
    "AppleSmoothFixedFontsSizeThreshold",
    "AppleWindowTabbingMode",
    "AutoHideTmuxClientSession",
    "ClickToSelectCommand",
    "Custom Color Presets",
    "Default Bookmark Guid",
    "DimInactiveSplitPanes",
    "ForceKeyboard",
    "GlobalKeyMap",
    "HapticFeedbackForEsc",
    "KeyboardLocale",
    "LeftControl",
    "NSAutoFillHeuristicControllerEnabled",
    "NSAutomaticCapitalizationEnabled",
    "NSAutomaticDashSubstitutionEnabled",
    "NSAutomaticPeriodSubstitutionEnabled",
    "NSAutomaticQuoteSubstitutionEnabled",
    "NSEnableWindowTabIndexing",
    "NSQuotedKeystrokeBinding",
    "NSRepeatCountBinding",
    "NSScrollAnimationEnabled",
    "New Bookmarks",
    "OpenArrangementAtStartup",
    "OpenNoWindowsAtStartup",
    "OpenTmuxWindowsIn",
    "PointerActions",
    "PreventEscapeSequenceFromClearingHistory",
    "Print In Black And White",
    "RemapModifiersGlobally",
    "SeparateStatusBarsPerPane",
    "ShowFullScreenTabBar",
    "SoundForEsc",
    "SUEnableAutomaticChecks",
    "SUSendProfileInfo",
    "UseTmuxStatusBar",
    "VisualIndicatorForEsc",
    "findMode_iTerm",
}


def load(path):
    with Path(path).open("rb") as file:
        return plistlib.load(file)


def capture(preferences):
    captured = {key: preferences[key] for key in PORTABLE_KEYS if key in preferences}
    if "New Bookmarks" in captured:
        captured["New Bookmarks"] = [dict(profile) for profile in captured["New Bookmarks"]]
    for profile in captured.get("New Bookmarks", []):
        if profile.get("Custom Directory") != "Yes":
            profile.pop("Working Directory", None)
        if profile.get("Custom Command") != "Yes":
            profile["Command"] = ""
    return captured


def main():
    mode, source, destination, *snapshot = sys.argv[1:]
    preferences = load(source)
    if mode == "capture":
        result = capture(preferences)
    elif mode == "merge":
        portable = load(snapshot[0])
        current = capture(preferences)
        if not preferences.get("LoadPrefsFromCustomFolder") and all(
            current.get(key) == value for key, value in portable.items()
        ):
            return
        result = {**preferences, **portable}
        if result.get("LoadPrefsFromCustomFolder"):
            result["LoadPrefsFromCustomFolder"] = False
    else:
        raise SystemExit(f"Unknown mode: {mode}")

    with Path(destination).open("wb") as file:
        plistlib.dump(result, file)


if __name__ == "__main__":
    main()

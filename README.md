# Compile Errors: Intake

Native iOS (SwiftUI, iOS 17+) sorting game. One sheet per level: cards arrive in
a tray, the manifest states how many of each bay it needs, and the tray has to
end empty. Wrong bays cost a strike; three strikes closes the sheet.

- 24 generated sheets in four families (decade, decade + quarantine, carrier + quarantine, year-and-carrier pairs)
- Daily sheet, same cards for everyone on the same UTC date
- Stars persist in UserDefaults; sheet N+1 unlocks when N is closed
- No third-party dependencies, no network calls, no accounts

import Testing
@testable import TafelKit

@Suite struct ProgrammTests {
    @Test func programmeMitFenster() {
        #expect(programmAus("/Applications/Visual Studio Code.app/Contents/Frameworks/Code Helper.app/Contents/MacOS/Code Helper") == "/Applications/Visual Studio Code.app")
        #expect(programmAus("/System/Applications/Utilities/Terminal.app/Contents/MacOS/Terminal") == "/System/Applications/Utilities/Terminal.app")
        #expect(programmAus("/Applications/Xcode.app/Contents/MacOS/Xcode") == "/Applications/Xcode.app")
    }

    @Test func ohneFenster() {
        #expect(programmAus("/bin/zsh") == nil)
        #expect(programmAus("/Users/max/Library/Application Support/Claude/claude-code/2.1/claude.app/Contents/MacOS/claude") == nil)
        #expect(programmAus("/opt/homebrew/Frameworks/Python.framework/Versions/3.14/Resources/Python.app/Contents/MacOS/Python") == nil)
    }

    /// Apples git und Python liegen im Xcode-Ordner. Startet ein Skript damit Claude, ist Xcode trotzdem nicht im Spiel.
    @Test(arguments: ["usr/bin/git", "Library/Frameworks/Python3.framework/Versions/3.9/Resources/Python.app/Contents/MacOS/Python"])
    func werkzeugeAusXcode(_ werkzeug: String) { #expect(programmAus("/Applications/Xcode.app/Contents/Developer/" + werkzeug) == nil) }
}

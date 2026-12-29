import XCTest

final class NFTSeaUITests: XCTestCase {

    private var app: XCUIApplication!

    override func setUp() {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchArguments = ["-resetWallet"]
    }

    /// Also saves the README screenshots, as attachments in the result bundle.
    private func capture(_ name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    private func openConnectScreen() {
        app.launch()
        let connect = app.buttons.firstMatch
        XCTAssertTrue(connect.waitForExistence(timeout: 30))
        capture("welcome")
        connect.tap()
        XCTAssertTrue(app.buttons["Create a new wallet"].waitForExistence(timeout: 5))
    }

    private func importWallet(_ button: String, secret: String) {
        app.buttons[button].tap()
        let input = app.textViews["secretInput"]
        XCTAssertTrue(input.waitForExistence(timeout: 5))
        input.tap()
        input.typeText(secret + "\n")
        app.buttons["Import Wallet"].firstMatch.tap()
    }

    /// The app asks for the device passcode before it signs. A simulator accepts any passcode.
    private func enterPasscodeIfAsked() {
        let field = XCUIApplication(bundleIdentifier: "com.apple.springboard").secureTextFields.firstMatch
        guard field.waitForExistence(timeout: 8) else { return }
        field.tap()
        field.typeText("1234\n")
    }

    func testCreatingAWalletRequiresABackup() {
        openConnectScreen()
        capture("connect")
        app.buttons["Create a new wallet"].tap()

        let phrase = app.staticTexts["recoveryPhrase"]
        XCTAssertTrue(phrase.waitForExistence(timeout: 15))
        XCTAssertTrue(phrase.label.contains("12. "))
        capture("recovery-phrase")

        let next = app.buttons["Continue"]
        XCTAssertFalse(next.isEnabled)
        app.switches["backedUpSwitch"].tap()
        XCTAssertTrue(next.isEnabled)
        next.tap()

        XCTAssertTrue(app.tabBars.firstMatch.waitForExistence(timeout: 5))
        capture("home")
    }

    func testAWrongPhraseIsExplained() {
        openConnectScreen()
        importWallet("Import recovery phrase", secret: "these are not the right words")
        XCTAssertTrue(app.alerts["Wallet not imported"].waitForExistence(timeout: 5))
    }

    /// Mints for real on a local chain. `Scripts/e2e.sh` starts one and passes its address.
    func testMintingShowsTheNewNFT() throws {
        let environment = ProcessInfo.processInfo.environment
        guard let rpc = environment["NFTSEA_RPC_URL"], let key = environment["NFTSEA_TEST_KEY"] else {
            throw XCTSkip("Run Scripts/e2e.sh to test against a local chain.")
        }
        app.launchEnvironment["NFTSEA_RPC_URL"] = rpc
        app.launchEnvironment["NFTSEA_CHAIN_ID"] = environment["NFTSEA_CHAIN_ID"]
        app.launchEnvironment["NFTSEA_CONTRACT"] = environment["NFTSEA_CONTRACT"]

        openConnectScreen()
        importWallet("Import private key", secret: key)
        let tabs = app.tabBars.firstMatch
        XCTAssertTrue(tabs.waitForExistence(timeout: 15))

        for name in ["Tidal Bloom", "Night Reef"] {
            app.buttons["Create NFT"].firstMatch.tap()
            let field = app.textFields["nftName"]
            XCTAssertTrue(field.waitForExistence(timeout: 5))
            field.tap()
            field.typeText(name)
            capture("create")
            app.buttons["mintButton"].tap()

            let confirm = app.alerts.buttons["Mint"]
            XCTAssertTrue(confirm.waitForExistence(timeout: 15))
            capture("confirm")
            confirm.tap()
            enterPasscodeIfAsked()

            let done = app.alerts["NFT minted"]
            XCTAssertTrue(done.waitForExistence(timeout: 30))
            done.buttons["OK"].tap()
            XCTAssertTrue(app.cells.containing(NSPredicate(format: "label BEGINSWITH %@", name)).firstMatch.waitForExistence(timeout: 15)
                || app.cells.matching(NSPredicate(format: "label BEGINSWITH %@", name)).firstMatch.waitForExistence(timeout: 5))
        }
        capture("my-nfts")

        tabs.buttons["Latest"].tap()
        XCTAssertTrue(app.cells.firstMatch.waitForExistence(timeout: 10))
        tabs.buttons["Profile"].tap()
        XCTAssertTrue(app.staticTexts["balance"].waitForExistence(timeout: 10))
        sleep(2)
        capture("profile")
    }
}

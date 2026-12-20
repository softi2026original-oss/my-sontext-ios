import XCTest

final class JournalSmoke: XCTestCase {
    override func setUp() {
        super.setUp()
        continueAfterFailure = false
    }

    private func snapshot(_ name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    func testCreateAndSearchWithinEachTab() {
        let app = XCUIApplication()
        app.launch()
        let addRecord = app.buttons["Добавить запись"]
        XCTAssertTrue(addRecord.waitForExistence(timeout: 12), "The supported device must open the journal")
        snapshot("01 Home")
        let salt = UUID().uuidString.prefix(6)
        let song = "Smoke\(salt)Song"
        let moment = "Smoke\(salt)Moment"

        func add(_ name: String, kind: String, date: String, screenshot: String) {
            addRecord.tap()
            let choice = app.buttons[kind].firstMatch
            XCTAssertTrue(choice.waitForExistence(timeout: 5))
            choice.tap()
            let title = app.textFields[kind == "Песня" ? "Название песни" : "Название момента"]
            XCTAssertTrue(title.waitForExistence(timeout: 5))
            let dateField = app.textFields["Дата: день, месяц, год"]
            XCTAssertTrue(dateField.exists)
            XCTAssertEqual(dateField.placeholderValue, "ДД.ММ.ГГГГ")
            if let value = dateField.value as? String { XCTAssertTrue(value.isEmpty || value == dateField.placeholderValue, "A new date must not be prefilled") }
            snapshot(screenshot)
            title.tap()
            title.typeText(name)
            let create = app.buttons["Создать"]
            XCTAssertTrue(create.exists && !create.isEnabled)
            dateField.tap()
            dateField.typeText(date + "\n")
            XCTAssertTrue(create.exists && create.isEnabled)
            create.tap()
            XCTAssertTrue(app.staticTexts[name].waitForExistence(timeout: 5))
        }

        add(song, kind: "Песня", date: "21.12.2026", screenshot: "02 Compact song creation")
        add(moment, kind: "Момент", date: "18.12.2027", screenshot: "03 Compact moment creation")
        XCTAssertFalse(app.staticTexts[song].exists)
        snapshot("04 Moments")

        let songs = app.buttons["Песни"].firstMatch
        XCTAssertTrue(songs.exists)
        songs.tap()
        XCTAssertTrue(app.staticTexts[song].waitForExistence(timeout: 5))
        XCTAssertFalse(app.staticTexts[moment].exists)
        let search = app.searchFields.firstMatch
        XCTAssertTrue(search.exists)
        search.tap()
        search.typeText("Smoke\(salt)")
        XCTAssertTrue(app.staticTexts[song].exists)
        XCTAssertFalse(app.staticTexts[moment].exists)
        snapshot("05 Scoped song search")

        let moments = app.buttons["Моменты"].firstMatch
        XCTAssertTrue(moments.exists)
        moments.tap()
        let momentSearch = app.searchFields.firstMatch
        momentSearch.tap()
        momentSearch.typeText("Smoke\(salt)")
        XCTAssertTrue(app.staticTexts[moment].exists)
        XCTAssertFalse(app.staticTexts[song].exists)
        snapshot("06 Scoped moment search")
    }
}

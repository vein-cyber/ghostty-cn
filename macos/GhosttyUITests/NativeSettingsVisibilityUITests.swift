import XCTest

final class NativeSettingsVisibilityUITests: GhosttyCustomConfigCase {
    override static var defaultTestSuite: XCTestSuite {
        XCTestSuite(forTestCaseClass: Self.self)
    }

    @MainActor
    func testAdvancedSearchDraftAndPreferenceSurviveNavigation() throws {
        let suite = "PaneJet.NativeSettingsVisibility.\(UUID().uuidString)"
        let app = try ghosttyApplication(defaultsSuite: suite)
        defer {
            app.terminate()
            UserDefaults(suiteName: suite)?.removePersistentDomain(forName: suite)
        }
        app.launchArguments += ["-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
        try updateConfig("confirm-close-surface = false\nwindow-position-x = 35\nwindow-vsync = false\n")
        let configPath = try XCTUnwrap(app.launchEnvironment["GHOSTTY_CONFIG_PATH"])
        let configURL = URL(fileURLWithPath: configPath)
        app.launch()

        func openSettings() -> XCUIElement {
            app.typeKey(",", modifierFlags: .command)
            let settings = app.windows["PaneJet Settings"]
            XCTAssertTrue(settings.waitForExistence(timeout: 5))
            return settings
        }

        let settings = openSettings()
        let advanced = settings.descendants(matching: .any)["settings.showAdvanced"].firstMatch
        XCTAssertEqual(String(describing: advanced.value ?? ""), "0")
        XCTAssertTrue(settings.staticTexts["Theme"].firstMatch.exists)
        capture(settings, named: "Common appearance settings")

        for (category, option) in [
            ("window", "window-new-tab-position"), ("terminal", "command"),
            ("shortcuts", "settings.addShortcut"), ("files", "settings.files.showsHidden"), ("application", "auto-update"),
        ] {
            settings.buttons["settings.category.\(category)"].click()
            let item = settings.descendants(matching: .any)[option].firstMatch
            XCTAssertTrue(item.waitForExistence(timeout: 5), option)
            if category == "files" {
                XCTAssertTrue(settings.descendants(matching: .any)["settings.files.defaultVisible"].firstMatch.exists)
                XCTAssertFalse(settings.descendants(matching: .any)["settings.files.position"].firstMatch.exists)
                XCTAssertFalse(settings.staticTexts["Sidebar position"].exists)
                capture(settings, named: "File management")
            }
        }

        let search = settings.textFields["settings.search"]
        search.click()
        search.typeText("window-position-x")
        let reveal = settings.buttons["settings.revealAdvanced"]
        XCTAssertTrue(reveal.waitForExistence(timeout: 5))
        XCTAssertTrue(reveal.label.contains("(1)"), reveal.label)
        let field = settings.textFields.matching(NSPredicate(format: "identifier == %@", "window-position-x")).firstMatch
        XCTAssertFalse(field.exists)
        capture(settings, named: "Advanced search match while hidden")

        reveal.click()
        XCTAssertEqual(String(describing: advanced.value ?? ""), "1")
        XCTAssertEqual(search.value as? String, "window-position-x")
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        XCTAssertTrue(field.isHittable)
        XCTAssertEqual(field.value as? String, "35")
        capture(settings, named: "Advanced search match revealed")
        field.click()
        field.typeKey("a", modifierFlags: .command)
        field.typeText("60")

        advanced.click()
        XCTAssertEqual(String(describing: advanced.value ?? ""), "0")
        XCTAssertFalse(field.exists)
        settings.buttons["settings.category.appearance"].click()
        settings.menuButtons["settings.configurationActions"].click()
        app.menuItems["Reload from Disk"].click()
        let save = settings.buttons["Save and Reload"]
        XCTAssertTrue(save.exists)
        save.click()
        let saved = try String(contentsOf: configURL, encoding: .utf8)
        XCTAssertTrue(saved.contains("window-position-x = 60"))
        XCTAssertTrue(saved.contains("window-vsync = false"))
        settings.menuButtons["settings.configurationActions"].click()
        app.menuItems["Reload from Disk"].click()

        advanced.click()
        search.click()
        search.typeText("Sidebar position")
        XCTAssertTrue(settings.staticTexts["No settings found."].exists)
        settings.buttons["_XCUI:CloseWindow"].click()
        _ = openSettings()
        XCTAssertEqual(String(describing: advanced.value ?? ""), "1")
        app.terminate()
        app.launch()
        _ = openSettings()
        XCTAssertEqual(String(describing: advanced.value ?? ""), "1")
    }

    @MainActor
    private func capture(_ window: XCUIElement, named name: String) {
        let attachment = XCTAttachment(screenshot: window.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}

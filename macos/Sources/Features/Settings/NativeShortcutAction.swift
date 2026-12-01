import Foundation

/// Labels for the Ghostty keybind action syntax. The serialized action remains unchanged.
enum NativeShortcutAction {
    static func title(for action: String, bundle: Bundle = .main) -> String {
        let name = action.prefix { $0 != ":" }
        guard let title = actionTitle(name, bundle: bundle) else { return action }
        let separator = action.index(action.startIndex, offsetBy: name.count)
        guard separator != action.endIndex else { return title }
        let parameter = action[action.index(after: separator)...]
        if parameter.isEmpty { return title }

        switch (name, parameter) {
        case ("copy_to_clipboard", "mixed"), ("open_config", "os_open"), ("close_tab", "this"):
            return title
        case ("close_tab", "other"):
            return String(localized: "Close Other Tabs", bundle: bundle)
        case ("close_tab", "right"):
            return String(localized: "Close Tabs to the Right", bundle: bundle)
        default:
            return "\(title) · \(parameterTitle(parameter, action: name, bundle: bundle))"
        }
    }

    private static func actionTitle(_ name: Substring, bundle: Bundle) -> String? {
        switch name {
        case "ignore": String(localized: "Ignore", bundle: bundle)
        case "unbind": String(localized: "Disable Shortcut", bundle: bundle)
        case "csi": String(localized: "Send CSI Sequence", bundle: bundle)
        case "esc": String(localized: "Send Escape Sequence", bundle: bundle)
        case "text": String(localized: "Send Text", bundle: bundle)
        case "cursor_key": String(localized: "Send Cursor Key", bundle: bundle)
        case "reset": String(localized: "Reset Terminal", bundle: bundle)
        case "copy_to_clipboard": String(localized: "Copy", bundle: bundle)
        case "paste_from_clipboard": String(localized: "Paste", bundle: bundle)
        case "paste_from_selection": String(localized: "Paste Selection", bundle: bundle)
        case "copy_url_to_clipboard": String(localized: "Copy URL", bundle: bundle)
        case "copy_title_to_clipboard": String(localized: "Copy Terminal Title", bundle: bundle)
        case "increase_font_size": String(localized: "Increase Font Size", bundle: bundle)
        case "decrease_font_size": String(localized: "Decrease Font Size", bundle: bundle)
        case "reset_font_size": String(localized: "Reset Font Size", bundle: bundle)
        case "set_font_size": String(localized: "Set Font Size", bundle: bundle)
        case "search": String(localized: "Search", bundle: bundle)
        case "search_selection": String(localized: "Search Selection", bundle: bundle)
        case "navigate_search": String(localized: "Navigate Search Results", bundle: bundle)
        case "start_search": String(localized: "Find…", bundle: bundle)
        case "end_search": String(localized: "Close Search", bundle: bundle)
        case "clear_screen": String(localized: "Clear Screen", bundle: bundle)
        case "select_all": String(localized: "Select All", bundle: bundle)
        case "scroll_to_top": String(localized: "Scroll to Top", bundle: bundle)
        case "scroll_to_bottom": String(localized: "Scroll to Bottom", bundle: bundle)
        case "scroll_to_selection": String(localized: "Scroll to Selection", bundle: bundle)
        case "scroll_to_row": String(localized: "Scroll to Row", bundle: bundle)
        case "scroll_page_up": String(localized: "Scroll Page Up", bundle: bundle)
        case "scroll_page_down": String(localized: "Scroll Page Down", bundle: bundle)
        case "scroll_page_fractional": String(localized: "Scroll by Fraction of a Page", bundle: bundle)
        case "scroll_page_lines": String(localized: "Scroll by Lines", bundle: bundle)
        case "adjust_selection": String(localized: "Adjust Selection", bundle: bundle)
        case "jump_to_prompt": String(localized: "Jump to Prompt", bundle: bundle)
        case "write_scrollback_file": String(localized: "Export Scrollback", bundle: bundle)
        case "write_screen_file": String(localized: "Export Screen Contents", bundle: bundle)
        case "write_selection_file": String(localized: "Export Selection", bundle: bundle)
        case "new_window": String(localized: "New Window", bundle: bundle)
        case "new_tab": String(localized: "New Tab", bundle: bundle)
        case "previous_tab": String(localized: "Previous Tab", bundle: bundle)
        case "next_tab": String(localized: "Next Tab", bundle: bundle)
        case "last_tab": String(localized: "Last Tab", bundle: bundle)
        case "goto_tab": String(localized: "Go to Tab", bundle: bundle)
        case "move_tab": String(localized: "Move Tab", bundle: bundle)
        case "move_tab_to_new_window": String(localized: "Move Tab to New Window", bundle: bundle)
        case "toggle_tab_overview": String(localized: "Toggle Tab Overview", bundle: bundle)
        case "prompt_surface_title": String(localized: "Rename Terminal…", bundle: bundle)
        case "prompt_tab_title": String(localized: "Rename Tab…", bundle: bundle)
        case "prompt_window_title": String(localized: "Rename Window…", bundle: bundle)
        case "set_surface_title": String(localized: "Set Terminal Title", bundle: bundle)
        case "set_tab_title": String(localized: "Set Tab Title", bundle: bundle)
        case "set_window_title": String(localized: "Set Window Title", bundle: bundle)
        case "new_split": String(localized: "New Split", bundle: bundle)
        case "goto_split": String(localized: "Focus Split", bundle: bundle)
        case "goto_window": String(localized: "Focus Window", bundle: bundle)
        case "toggle_split_zoom": String(localized: "Toggle Split Zoom", bundle: bundle)
        case "toggle_readonly": String(localized: "Toggle Terminal Read-only", bundle: bundle)
        case "resize_split": String(localized: "Resize Split", bundle: bundle)
        case "equalize_splits": String(localized: "Equalize Splits", bundle: bundle)
        case "reset_window_size": String(localized: "Reset Window Size", bundle: bundle)
        case "inspector": String(localized: "Terminal Inspector", bundle: bundle)
        case "show_gtk_inspector": String(localized: "Show GTK Inspector", bundle: bundle)
        case "show_on_screen_keyboard": String(localized: "Show On-Screen Keyboard", bundle: bundle)
        case "open_config": String(localized: "Open Settings", bundle: bundle)
        case "reload_config": String(localized: "Reload Configuration", bundle: bundle)
        case "set_window_theme": String(localized: "Set Window Theme", bundle: bundle)
        case "close_surface": String(localized: "Close Terminal", bundle: bundle)
        case "close_tab": String(localized: "Close Tab", bundle: bundle)
        case "close_window": String(localized: "Close Window", bundle: bundle)
        case "close_all_windows": String(localized: "Close All Windows", bundle: bundle)
        case "toggle_maximize": String(localized: "Toggle Maximize", bundle: bundle)
        case "toggle_fullscreen": String(localized: "Toggle Full Screen", bundle: bundle)
        case "toggle_window_decorations": String(localized: "Toggle Window Decorations", bundle: bundle)
        case "toggle_window_float_on_top": String(localized: "Toggle Always on Top", bundle: bundle)
        case "toggle_secure_input": String(localized: "Toggle Secure Input", bundle: bundle)
        case "toggle_mouse_reporting": String(localized: "Toggle Mouse Reporting", bundle: bundle)
        case "toggle_command_palette": String(localized: "Command Palette", bundle: bundle)
        case "toggle_quick_terminal": String(localized: "Toggle Quick Terminal", bundle: bundle)
        case "toggle_visibility": String(localized: "Toggle App Visibility", bundle: bundle)
        case "toggle_background_opacity": String(localized: "Toggle Background Opacity", bundle: bundle)
        case "check_for_updates": String(localized: "Check for Updates…", bundle: bundle)
        case "undo": String(localized: "Undo", bundle: bundle)
        case "redo": String(localized: "Redo", bundle: bundle)
        case "end_key_sequence": String(localized: "End Key Sequence", bundle: bundle)
        case "activate_key_table": String(localized: "Activate Key Table", bundle: bundle)
        case "activate_key_table_once": String(localized: "Activate Key Table Once", bundle: bundle)
        case "deactivate_key_table": String(localized: "Deactivate Key Table", bundle: bundle)
        case "deactivate_all_key_tables": String(localized: "Deactivate All Key Tables", bundle: bundle)
        case "quit": String(localized: "Quit", bundle: bundle)
        case "crash": String(localized: "Test Crash", bundle: bundle)
        default: nil
        }
    }

    private static func parameterTitle(_ value: Substring, action: Substring, bundle: Bundle) -> String {
        switch action {
        case "new_split", "goto_split", "resize_split", "goto_window", "navigate_search", "adjust_selection",
             "copy_to_clipboard", "write_scrollback_file", "write_screen_file", "write_selection_file",
             "open_config", "inspector", "set_window_theme", "crash":
            return value.split(separator: ",", omittingEmptySubsequences: false).map { token in
                optionTitle(token, bundle: bundle)
            }.joined(separator: " · ")
        default:
            return String(value)
        }
    }

    private static func optionTitle(_ value: Substring, bundle: Bundle) -> String {
        switch value {
        case "left": String(localized: "Left Side", bundle: bundle)
        case "right": String(localized: "Right Side", bundle: bundle)
        case "up", "top": String(localized: "Above", bundle: bundle)
        case "down", "bottom": String(localized: "Below", bundle: bundle)
        case "next": String(localized: "Next", bundle: bundle)
        case "previous": String(localized: "Previous", bundle: bundle)
        case "auto": String(localized: "Automatic", bundle: bundle)
        case "plain": String(localized: "Plain Text", bundle: bundle)
        case "vt": String(localized: "ANSI Escape Sequences", bundle: bundle)
        case "html": "HTML"
        case "copy": String(localized: "Copy", bundle: bundle)
        case "paste": String(localized: "Paste", bundle: bundle)
        case "open": String(localized: "Open", bundle: bundle)
        case "new_window": String(localized: "New Window", bundle: bundle)
        case "toggle": String(localized: "Toggle", bundle: bundle)
        case "show": String(localized: "Show", bundle: bundle)
        case "hide": String(localized: "Hide", bundle: bundle)
        case "config": String(localized: "Configuration", bundle: bundle)
        case "system": String(localized: "System", bundle: bundle)
        case "light": String(localized: "Light", bundle: bundle)
        case "dark": String(localized: "Dark", bundle: bundle)
        case "main": String(localized: "Main Thread", bundle: bundle)
        case "io": String(localized: "I/O Thread", bundle: bundle)
        case "render": String(localized: "Render Thread", bundle: bundle)
        case "page_up": String(localized: "Previous Page", bundle: bundle)
        case "page_down": String(localized: "Next Page", bundle: bundle)
        case "home": String(localized: "Beginning of Buffer", bundle: bundle)
        case "end": String(localized: "End of Buffer", bundle: bundle)
        case "beginning_of_line": String(localized: "Beginning of Line", bundle: bundle)
        case "end_of_line": String(localized: "End of Line", bundle: bundle)
        default: String(value)
        }
    }
}

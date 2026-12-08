//
//  FontesApp.swift
//  Leaf
//
//  Created by João Cláudio dos Santos Souza on 07/12/26.
//

import SwiftUI

/// Leaf text styles for use with SwiftUI’s `font(_:)` modifier.
///
/// To apply fonts in accordance with the Design System, use the `.font` modifier as shown in the example below.
///
/// ```swift
/// VStack(alignment: .leading) {
///     Text("House Task")
///         .font(AppFont.largeTitle)
///     Text("Today")
///         .font(AppFont.title2Emphasized)
///     Text("Wash the dishes")
///         .font(AppFont.body)
/// }
/// ```
enum AppFont {

    /// The PostScript names of the bundled Grandstander fonts.
    private static let regular = "Grandstander-Regular"
    private static let bold = "Grandstander-Bold"
    private static let extraBold = "Grandstander-ExtraBold"

    /// Main screen title in Grandstander Bold, with a base size of 34 pt.
    static let largeTitle = Font.custom(bold, size: 34, relativeTo: .largeTitle)
    
    /// Emphasized variant of the main title in Grandstander ExtraBold, with a base size of 34 pt.
    static let largeTitleEmphasized = Font.custom(extraBold, size: 34, relativeTo: .largeTitle)

    /// First-level heading in Grandstander Regular, with a base size of 28 pt.
    static let title1 = Font.custom(regular, size: 28, relativeTo: .title)
    
    /// First-level heading in Grandstander Bold, with a base size of 28 pt.
    static let title1Emphasized = Font.custom(bold, size: 28, relativeTo: .title)

    /// Second-level heading in Grandstander Regular, with a base size of 22 pt.
    static let title2 = Font.custom(regular, size: 22, relativeTo: .title2)
    
    /// Second-level heading in Grandstander Bold, with a base size of 22 pt.
    static let title2Emphasized = Font.custom(bold, size: 22, relativeTo: .title2)

    /// Third-level heading in SF Pro Rounded Regular, with a base size of 20 pt.
    static let title3 = Font.system(.title3, design: .rounded)
    
    /// Main reading text in SF Pro Rounded Regular, with a base size of 17 pt.
    static let body = Font.system(.body, design: .rounded)
    
    /// Highlighted excerpt within the body text in SF Pro Rounded Bold, with a base size of 17 pt.
    static let bodyEmphasized = Font.system(.body, design: .rounded).weight(.bold)
    
    /// Supporting text in SF Pro Rounded Regular, with a base size of 16 pt.
    static let callout = Font.system(.callout, design: .rounded)
    
    /// Subtitle or secondary information in SF Pro Rounded Regular, with a base size of 15 pt.
    static let subheadline = Font.system(.subheadline, design: .rounded)
    
    /// Supplementary note in SF Pro Rounded Regular, with a base size of 13 pt.
    static let footnote = Font.system(.footnote, design: .rounded)
    
    /// Caption in SF Pro Rounded Regular, with a base size of 12 pt.
    static let caption1 = Font.system(.caption, design: .rounded)
    
    /// Compact caption in SF Pro Rounded Regular, with a base size of 11 pt.
    static let caption2 = Font.system(.caption2, design: .rounded)
}


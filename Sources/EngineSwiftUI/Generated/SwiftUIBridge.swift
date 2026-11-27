import Charts
import EngineVM
import Foundation
import SwiftUI

let swiftUIMaximumLineLimit = 50

let apisRunningTheirActionWithoutAUser: Set<Int> = [883, 884]

let apisListingTheirContentAsElements: Set<Int> = [249, 439, 441, 443, 445, 446, 447, 448, 449, 450, 451]

@MainActor
func value_AccessibilityActionCategory(_ id: Int, _ tokens: RenderContext) -> AccessibilityActionCategory {
    switch id {
    case 1: return AccessibilityActionCategory.edit
    default: return AccessibilityActionCategory.`default`
    }
}

@MainActor
func value_AccessibilityChildBehavior(_ id: Int, _ tokens: RenderContext) -> AccessibilityChildBehavior {
    switch id {
    case 1: return AccessibilityChildBehavior.contain
    case 2: return AccessibilityChildBehavior.ignore
    default: return AccessibilityChildBehavior.combine
    }
}

@MainActor
func value_AccessibilityHeadingLevel(_ id: Int, _ tokens: RenderContext) -> AccessibilityHeadingLevel {
    switch id {
    case 1: return AccessibilityHeadingLevel.h2
    case 2: return AccessibilityHeadingLevel.h3
    case 3: return AccessibilityHeadingLevel.h4
    case 4: return AccessibilityHeadingLevel.h5
    case 5: return AccessibilityHeadingLevel.h6
    case 6: return AccessibilityHeadingLevel.unspecified
    default: return AccessibilityHeadingLevel.h1
    }
}

@MainActor
func value_AccessibilityTextContentType(_ id: Int, _ tokens: RenderContext) -> AccessibilityTextContentType {
    switch id {
    case 1: return AccessibilityTextContentType.fileSystem
    case 2: return AccessibilityTextContentType.messaging
    case 3: return AccessibilityTextContentType.narrative
    case 4: return AccessibilityTextContentType.plain
    case 5: return AccessibilityTextContentType.sourceCode
    case 6: return AccessibilityTextContentType.spreadsheet
    case 7: return AccessibilityTextContentType.wordProcessing
    default: return AccessibilityTextContentType.console
    }
}

@MainActor
func value_AccessibilityTraits(_ id: Int, _ tokens: RenderContext) -> AccessibilityTraits {
    switch id {
    case 1: return AccessibilityTraits.causesPageTurn
    case 2: return AccessibilityTraits.isButton
    case 3: return AccessibilityTraits.isHeader
    case 4: return AccessibilityTraits.isImage
    case 5: return AccessibilityTraits.isKeyboardKey
    case 6: return AccessibilityTraits.isLink
    case 7: return AccessibilityTraits.isModal
    case 8: return AccessibilityTraits.isSearchField
    case 9: return AccessibilityTraits.isSelected
    case 10: return AccessibilityTraits.isStaticText
    case 11: return AccessibilityTraits.isSummaryElement
    case 12: return AccessibilityTraits.isTabBar
    case 13: return AccessibilityTraits.isToggle
    case 14: return AccessibilityTraits.playsSound
    case 15: return AccessibilityTraits.startsMediaSession
    case 16: return AccessibilityTraits.updatesFrequently
    default: return AccessibilityTraits.allowsDirectInteraction
    }
}

#if os(iOS)
@MainActor
func value_AdaptableTabBarPlacement(_ id: Int, _ tokens: RenderContext) -> AdaptableTabBarPlacement {
    switch id {
    case 1: return AdaptableTabBarPlacement.sidebar
    case 2: return AdaptableTabBarPlacement.tabBar
    default: return AdaptableTabBarPlacement.automatic
    }
}
#endif

@MainActor
func value_Alignment(_ id: Int, _ tokens: RenderContext) -> Alignment {
    switch id {
    case 1: return Alignment.bottomLeading
    case 2: return Alignment.bottomTrailing
    case 3: return Alignment.center
    case 4: return Alignment.centerFirstTextBaseline
    case 5: return Alignment.centerLastTextBaseline
    case 6: return Alignment.leading
    case 7: return Alignment.leadingFirstTextBaseline
    case 8: return Alignment.leadingLastTextBaseline
    case 9: return Alignment.top
    case 10: return Alignment.topLeading
    case 11: return Alignment.topTrailing
    case 12: return Alignment.trailing
    case 13: return Alignment.trailingFirstTextBaseline
    case 14: return Alignment.trailingLastTextBaseline
    default: return Alignment.bottom
    }
}

#if os(macOS)
@MainActor
func value_AlternatingRowBackgroundBehavior(_ id: Int, _ tokens: RenderContext) -> AlternatingRowBackgroundBehavior {
    switch id {
    case 1: return AlternatingRowBackgroundBehavior.disabled
    case 2: return AlternatingRowBackgroundBehavior.enabled
    default: return AlternatingRowBackgroundBehavior.automatic
    }
}
#endif

@MainActor
func value_Angle(_ id: Int, _ tokens: RenderContext) -> Angle {
    switch id {
    default: return Angle.zero
    }
}

@MainActor
func value_Animation(_ id: Int, _ tokens: RenderContext) -> Animation {
    switch id {
    case 1: return Animation.`default`
    case 2: return Animation.easeIn
    case 3: return Animation.easeInOut
    case 4: return Animation.easeOut
    case 5: return Animation.interactiveSpring
    case 6: return Animation.interpolatingSpring
    case 7: return Animation.linear
    case 8: return Animation.smooth
    case 9: return Animation.snappy
    case 10: return Animation.spring
    default: return Animation.bouncy
    }
}

@MainActor
func value_AnnotationOverflowResolution(_ id: Int, _ tokens: RenderContext) -> AnnotationOverflowResolution {
    switch id {
    default: return AnnotationOverflowResolution.automatic
    }
}

@MainActor
func value_AnnotationPosition(_ id: Int, _ tokens: RenderContext) -> AnnotationPosition {
    switch id {
    case 1: return AnnotationPosition.bottom
    case 2: return AnnotationPosition.bottomLeading
    case 3: return AnnotationPosition.bottomTrailing
    case 4: return AnnotationPosition.leading
    case 5: return AnnotationPosition.overlay
    case 6: return AnnotationPosition.top
    case 7: return AnnotationPosition.topLeading
    case 8: return AnnotationPosition.topTrailing
    case 9: return AnnotationPosition.trailing
    default: return AnnotationPosition.automatic
    }
}

@MainActor
func value_AnyShapeStyleValue(_ id: Int, _ tokens: RenderContext) -> AnyShapeStyle {
    switch id {
    case 1: return AnyShapeStyle(tokens.color("black") ?? Color.black)
    case 2: return AnyShapeStyle(tokens.color("blue") ?? Color.blue)
    case 3: return AnyShapeStyle(tokens.color("brown") ?? Color.brown)
    case 4: return AnyShapeStyle(tokens.color("clear") ?? Color.clear)
    case 5: return AnyShapeStyle(tokens.color("cyan") ?? Color.cyan)
    case 6: return AnyShapeStyle(tokens.color("gray") ?? Color.gray)
    case 7: return AnyShapeStyle(tokens.color("green") ?? Color.green)
    case 8: return AnyShapeStyle(tokens.color("indigo") ?? Color.indigo)
    case 9: return AnyShapeStyle(tokens.color("mint") ?? Color.mint)
    case 10: return AnyShapeStyle(tokens.color("orange") ?? Color.orange)
    case 11: return AnyShapeStyle(tokens.color("pink") ?? Color.pink)
    case 12: return AnyShapeStyle(tokens.color("primary") ?? Color.primary)
    case 13: return AnyShapeStyle(tokens.color("purple") ?? Color.purple)
    case 14: return AnyShapeStyle(tokens.color("red") ?? Color.red)
    case 15: return AnyShapeStyle(tokens.color("secondary") ?? Color.secondary)
    case 16: return AnyShapeStyle(tokens.color("teal") ?? Color.teal)
    case 17: return AnyShapeStyle(tokens.color("white") ?? Color.white)
    case 18: return AnyShapeStyle(tokens.color("yellow") ?? Color.yellow)
    case 19: return AnyShapeStyle(BackgroundStyle.background)
    case 20: return AnyShapeStyle(Material.bar)
    case 21: return AnyShapeStyle(tokens.color("black") ?? Color.black)
    case 22: return AnyShapeStyle(tokens.color("blue") ?? Color.blue)
    case 23: return AnyShapeStyle(tokens.color("brown") ?? Color.brown)
    case 24: return AnyShapeStyle(tokens.color("clear") ?? Color.clear)
    case 25: return AnyShapeStyle(tokens.color("cyan") ?? Color.cyan)
    case 26: return AnyShapeStyle(FillShapeStyle.fill)
    case 27: return AnyShapeStyle(ForegroundStyle.foreground)
    case 28: return AnyShapeStyle(tokens.color("gray") ?? Color.gray)
    case 29: return AnyShapeStyle(tokens.color("green") ?? Color.green)
    case 30: return AnyShapeStyle(tokens.color("indigo") ?? Color.indigo)
    case 31: return AnyShapeStyle(LinkShapeStyle.link)
    case 32: return AnyShapeStyle(tokens.color("mint") ?? Color.mint)
    case 33: return AnyShapeStyle(tokens.color("orange") ?? Color.orange)
    case 34: return AnyShapeStyle(tokens.color("pink") ?? Color.pink)
    case 35: return AnyShapeStyle(PlaceholderTextShapeStyle.placeholder)
    case 36: return AnyShapeStyle(HierarchicalShapeStyle.primary)
    case 37: return AnyShapeStyle(tokens.color("purple") ?? Color.purple)
    case 38: return AnyShapeStyle(HierarchicalShapeStyle.quaternary)
    case 39: return AnyShapeStyle(HierarchicalShapeStyle.quinary)
    case 40: return AnyShapeStyle(tokens.color("red") ?? Color.red)
    case 41: return AnyShapeStyle(Material.regularMaterial)
    case 42: return AnyShapeStyle(HierarchicalShapeStyle.secondary)
    case 43: return AnyShapeStyle(SelectionShapeStyle.selection)
    case 44: return AnyShapeStyle(SeparatorShapeStyle.separator)
    case 45: return AnyShapeStyle(tokens.color("teal") ?? Color.teal)
    case 46: return AnyShapeStyle(HierarchicalShapeStyle.tertiary)
    case 47: return AnyShapeStyle(Material.thickMaterial)
    case 48: return AnyShapeStyle(Material.thinMaterial)
    case 49: return AnyShapeStyle(TintShapeStyle.tint)
    case 50: return AnyShapeStyle(Material.ultraThickMaterial)
    case 51: return AnyShapeStyle(Material.ultraThinMaterial)
    case 52: return AnyShapeStyle(tokens.color("white") ?? Color.white)
    case 53: return AnyShapeStyle(WindowBackgroundShapeStyle.windowBackground)
    case 54: return AnyShapeStyle(tokens.color("yellow") ?? Color.yellow)
    default: return AnyShapeStyle(tokens.color("accentColor") ?? Color.accentColor)
    }
}

@MainActor
func value_AnyTransition(_ id: Int, _ tokens: RenderContext) -> AnyTransition {
    switch id {
    case 1: return AnyTransition.opacity
    case 2: return AnyTransition.scale
    case 3: return AnyTransition.slide
    default: return AnyTransition.identity
    }
}

@MainActor
func value_Axis(_ id: Int, _ tokens: RenderContext) -> Axis {
    switch id {
    case 1: return Axis.vertical
    default: return Axis.horizontal
    }
}

@MainActor
func value_Axis_Set(_ id: Int, _ tokens: RenderContext) -> Axis.Set {
    switch id {
    case 1: return Axis.Set.vertical
    default: return Axis.Set.horizontal
    }
}

@MainActor
func value_BadgeProminence(_ id: Int, _ tokens: RenderContext) -> BadgeProminence {
    switch id {
    case 1: return BadgeProminence.increased
    case 2: return BadgeProminence.standard
    default: return BadgeProminence.decreased
    }
}

@MainActor
func value_BlendMode(_ id: Int, _ tokens: RenderContext) -> BlendMode {
    switch id {
    case 1: return BlendMode.colorBurn
    case 2: return BlendMode.colorDodge
    case 3: return BlendMode.darken
    case 4: return BlendMode.destinationOut
    case 5: return BlendMode.destinationOver
    case 6: return BlendMode.difference
    case 7: return BlendMode.exclusion
    case 8: return BlendMode.hardLight
    case 9: return BlendMode.hue
    case 10: return BlendMode.lighten
    case 11: return BlendMode.luminosity
    case 12: return BlendMode.multiply
    case 13: return BlendMode.normal
    case 14: return BlendMode.overlay
    case 15: return BlendMode.plusDarker
    case 16: return BlendMode.plusLighter
    case 17: return BlendMode.saturation
    case 18: return BlendMode.screen
    case 19: return BlendMode.softLight
    case 20: return BlendMode.sourceAtop
    default: return BlendMode.color
    }
}

@MainActor
func value_ButtonBorderShape(_ id: Int, _ tokens: RenderContext) -> ButtonBorderShape {
    switch id {
    case 1: return ButtonBorderShape.capsule
    case 2: return ButtonBorderShape.circle
    case 3: return ButtonBorderShape.roundedRectangle
    default: return ButtonBorderShape.automatic
    }
}

@MainActor
func value_ButtonRepeatBehavior(_ id: Int, _ tokens: RenderContext) -> ButtonRepeatBehavior {
    switch id {
    case 1: return ButtonRepeatBehavior.disabled
    case 2: return ButtonRepeatBehavior.enabled
    default: return ButtonRepeatBehavior.automatic
    }
}

@MainActor
func value_ButtonRole(_ id: Int, _ tokens: RenderContext) -> ButtonRole {
    switch id {
    case 1: return ButtonRole.close
    case 2: return ButtonRole.confirm
    case 3: return ButtonRole.destructive
    default: return ButtonRole.cancel
    }
}

@MainActor
func value_ButtonSizing(_ id: Int, _ tokens: RenderContext) -> ButtonSizing {
    switch id {
    case 1: return ButtonSizing.fitted
    case 2: return ButtonSizing.flexible
    default: return ButtonSizing.automatic
    }
}

@MainActor
func value_Chart3DCameraProjection(_ id: Int, _ tokens: RenderContext) -> Chart3DCameraProjection {
    switch id {
    case 1: return Chart3DCameraProjection.orthographic
    case 2: return Chart3DCameraProjection.perspective
    default: return Chart3DCameraProjection.automatic
    }
}

@MainActor
func value_Chart3DPose(_ id: Int, _ tokens: RenderContext) -> Chart3DPose {
    switch id {
    case 1: return Chart3DPose.bottom
    case 2: return Chart3DPose.`default`
    case 3: return Chart3DPose.front
    case 4: return Chart3DPose.left
    case 5: return Chart3DPose.right
    case 6: return Chart3DPose.top
    default: return Chart3DPose.back
    }
}

@MainActor
func value_Color(_ id: Int, _ tokens: RenderContext) -> Color {
    switch id {
    case 1: return tokens.color("black") ?? Color.black
    case 2: return tokens.color("blue") ?? Color.blue
    case 3: return tokens.color("brown") ?? Color.brown
    case 4: return tokens.color("clear") ?? Color.clear
    case 5: return tokens.color("cyan") ?? Color.cyan
    case 6: return tokens.color("gray") ?? Color.gray
    case 7: return tokens.color("green") ?? Color.green
    case 8: return tokens.color("indigo") ?? Color.indigo
    case 9: return tokens.color("mint") ?? Color.mint
    case 10: return tokens.color("orange") ?? Color.orange
    case 11: return tokens.color("pink") ?? Color.pink
    case 12: return tokens.color("primary") ?? Color.primary
    case 13: return tokens.color("purple") ?? Color.purple
    case 14: return tokens.color("red") ?? Color.red
    case 15: return tokens.color("secondary") ?? Color.secondary
    case 16: return tokens.color("teal") ?? Color.teal
    case 17: return tokens.color("white") ?? Color.white
    case 18: return tokens.color("yellow") ?? Color.yellow
    default: return tokens.color("accentColor") ?? Color.accentColor
    }
}

@MainActor
func value_Color_RGBColorSpace(_ id: Int, _ tokens: RenderContext) -> Color.RGBColorSpace {
    switch id {
    case 1: return Color.RGBColorSpace.sRGB
    case 2: return Color.RGBColorSpace.sRGBLinear
    default: return Color.RGBColorSpace.displayP3
    }
}

@MainActor
func value_ColorRenderingMode(_ id: Int, _ tokens: RenderContext) -> ColorRenderingMode {
    switch id {
    case 1: return ColorRenderingMode.linear
    case 2: return ColorRenderingMode.nonLinear
    default: return ColorRenderingMode.extendedLinear
    }
}

@MainActor
func value_ColorScheme(_ id: Int, _ tokens: RenderContext) -> ColorScheme {
    switch id {
    case 1: return ColorScheme.light
    default: return ColorScheme.dark
    }
}

@MainActor
func value_ColorStyleValue(_ id: Int, _ tokens: RenderContext) -> AnyShapeStyle {
    switch id {
    case 1: return AnyShapeStyle(tokens.color("black") ?? Color.black)
    case 2: return AnyShapeStyle(tokens.color("blue") ?? Color.blue)
    case 3: return AnyShapeStyle(tokens.color("brown") ?? Color.brown)
    case 4: return AnyShapeStyle(tokens.color("clear") ?? Color.clear)
    case 5: return AnyShapeStyle(tokens.color("cyan") ?? Color.cyan)
    case 6: return AnyShapeStyle(tokens.color("gray") ?? Color.gray)
    case 7: return AnyShapeStyle(tokens.color("green") ?? Color.green)
    case 8: return AnyShapeStyle(tokens.color("indigo") ?? Color.indigo)
    case 9: return AnyShapeStyle(tokens.color("mint") ?? Color.mint)
    case 10: return AnyShapeStyle(tokens.color("orange") ?? Color.orange)
    case 11: return AnyShapeStyle(tokens.color("pink") ?? Color.pink)
    case 12: return AnyShapeStyle(tokens.color("primary") ?? Color.primary)
    case 13: return AnyShapeStyle(tokens.color("purple") ?? Color.purple)
    case 14: return AnyShapeStyle(tokens.color("red") ?? Color.red)
    case 15: return AnyShapeStyle(tokens.color("secondary") ?? Color.secondary)
    case 16: return AnyShapeStyle(tokens.color("teal") ?? Color.teal)
    case 17: return AnyShapeStyle(tokens.color("white") ?? Color.white)
    case 18: return AnyShapeStyle(tokens.color("yellow") ?? Color.yellow)
    default: return AnyShapeStyle(tokens.color("accentColor") ?? Color.accentColor)
    }
}

@available(macOS 27.1, iOS 27.1, *)
@MainActor
func value_ContentMarginGuide(_ id: Int, _ tokens: RenderContext) -> ContentMarginGuide {
    switch id {
    default: return ContentMarginGuide.container
    }
}

@MainActor
func value_ContentMarginPlacement(_ id: Int, _ tokens: RenderContext) -> ContentMarginPlacement {
    switch id {
    case 1: return ContentMarginPlacement.scrollContent
    case 2: return ContentMarginPlacement.scrollIndicators
    default: return ContentMarginPlacement.automatic
    }
}

@MainActor
func value_ContentMode(_ id: Int, _ tokens: RenderContext) -> ContentMode {
    switch id {
    case 1: return ContentMode.fit
    default: return ContentMode.fill
    }
}

@MainActor
func value_ContentShapeKinds(_ id: Int, _ tokens: RenderContext) -> ContentShapeKinds {
    switch id {
#if os(iOS)
    case 1: return ContentShapeKinds.contextMenuPreview
#endif
    case 2: return ContentShapeKinds.dragPreview
#if os(macOS)
    case 3: return ContentShapeKinds.focusEffect
#endif
#if os(iOS)
    case 4: return ContentShapeKinds.hoverEffect
#endif
    case 5: return ContentShapeKinds.interaction
    default: return ContentShapeKinds.accessibility
    }
}

#if os(iOS)
@MainActor
func value_ContentToolbarPlacement(_ id: Int, _ tokens: RenderContext) -> ContentToolbarPlacement {
    switch id {
    default: return ContentToolbarPlacement.tabViewSidebar
    }
}
#endif

@MainActor
func value_ContentTransition(_ id: Int, _ tokens: RenderContext) -> ContentTransition {
    switch id {
    case 1: return ContentTransition.interpolate
    case 2: return ContentTransition.opacity
    case 3: return ContentTransition.symbolEffect
    default: return ContentTransition.identity
    }
}

@MainActor
func value_ControlSize(_ id: Int, _ tokens: RenderContext) -> ControlSize {
    switch id {
    case 1: return ControlSize.large
    case 2: return ControlSize.mini
    case 3: return ControlSize.regular
    case 4: return ControlSize.small
    default: return ControlSize.extraLarge
    }
}

#if os(macOS)
@MainActor
func value_DialogSeverity(_ id: Int, _ tokens: RenderContext) -> DialogSeverity {
    switch id {
    case 1: return DialogSeverity.critical
    case 2: return DialogSeverity.standard
    default: return DialogSeverity.automatic
    }
}
#endif

#if os(macOS)
@MainActor
func value_DragDropPreviewsFormation(_ id: Int, _ tokens: RenderContext) -> DragDropPreviewsFormation {
    switch id {
    case 1: return DragDropPreviewsFormation.list
    case 2: return DragDropPreviewsFormation.none
    case 3: return DragDropPreviewsFormation.pile
    case 4: return DragDropPreviewsFormation.stack
    default: return DragDropPreviewsFormation.`default`
    }
}
#endif

@MainActor
func value_DynamicTypeSize(_ id: Int, _ tokens: RenderContext) -> DynamicTypeSize {
    switch id {
    case 1: return DynamicTypeSize.accessibility2
    case 2: return DynamicTypeSize.accessibility3
    case 3: return DynamicTypeSize.accessibility4
    case 4: return DynamicTypeSize.accessibility5
    case 5: return DynamicTypeSize.large
    case 6: return DynamicTypeSize.medium
    case 7: return DynamicTypeSize.small
    case 8: return DynamicTypeSize.xLarge
    case 9: return DynamicTypeSize.xSmall
    case 10: return DynamicTypeSize.xxLarge
    case 11: return DynamicTypeSize.xxxLarge
    default: return DynamicTypeSize.accessibility1
    }
}

@MainActor
func value_Edge(_ id: Int, _ tokens: RenderContext) -> Edge {
    switch id {
    case 1: return Edge.leading
    case 2: return Edge.top
    case 3: return Edge.trailing
    default: return Edge.bottom
    }
}

@MainActor
func value_Edge_Corner_Style(_ id: Int, _ tokens: RenderContext) -> Edge.Corner.Style {
    switch id {
    default: return Edge.Corner.Style.concentric
    }
}

@MainActor
func value_Edge_Set(_ id: Int, _ tokens: RenderContext) -> Edge.Set {
    switch id {
    case 1: return Edge.Set.bottom
    case 2: return Edge.Set.horizontal
    case 3: return Edge.Set.leading
    case 4: return Edge.Set.top
    case 5: return Edge.Set.trailing
    case 6: return Edge.Set.vertical
    default: return Edge.Set.all
    }
}

#if os(macOS)
@MainActor
func value_EventModifiers(_ id: Int, _ tokens: RenderContext) -> EventModifiers {
    switch id {
    case 1: return EventModifiers.capsLock
    case 2: return EventModifiers.command
    case 3: return EventModifiers.control
    case 4: return EventModifiers.numericPad
    case 5: return EventModifiers.option
    case 6: return EventModifiers.shift
    default: return EventModifiers.all
    }
}
#endif

@MainActor
func value_FileDialogBrowserOptions(_ id: Int, _ tokens: RenderContext) -> FileDialogBrowserOptions {
    switch id {
    case 1: return FileDialogBrowserOptions.enumeratePackages
    case 2: return FileDialogBrowserOptions.includeHiddenFiles
    default: return FileDialogBrowserOptions.displayFileExtensions
    }
}

@MainActor
func value_FocusInteractions(_ id: Int, _ tokens: RenderContext) -> FocusInteractions {
    switch id {
    case 1: return FocusInteractions.automatic
    case 2: return FocusInteractions.edit
    default: return FocusInteractions.activate
    }
}

@MainActor
func value_Font(_ id: Int, _ tokens: RenderContext) -> Font {
    switch id {
    case 1: return tokens.font("callout") ?? Font.callout
    case 2: return tokens.font("caption") ?? Font.caption
    case 3: return tokens.font("caption2") ?? Font.caption2
    case 4: return tokens.font("default") ?? Font.`default`
    case 5: return tokens.font("footnote") ?? Font.footnote
    case 6: return tokens.font("headline") ?? Font.headline
    case 7: return tokens.font("largeTitle") ?? Font.largeTitle
    case 8: return tokens.font("subheadline") ?? Font.subheadline
    case 9: return tokens.font("title") ?? Font.title
    case 10: return tokens.font("title2") ?? Font.title2
    case 11: return tokens.font("title3") ?? Font.title3
    default: return tokens.font("body") ?? Font.body
    }
}

@MainActor
func value_Font_Design(_ id: Int, _ tokens: RenderContext) -> Font.Design {
    switch id {
    case 1: return Font.Design.monospaced
    case 2: return Font.Design.rounded
    case 3: return Font.Design.serif
    default: return Font.Design.`default`
    }
}

@MainActor
func value_Font_Leading(_ id: Int, _ tokens: RenderContext) -> Font.Leading {
    switch id {
    case 1: return Font.Leading.standard
    case 2: return Font.Leading.tight
    default: return Font.Leading.loose
    }
}

@MainActor
func value_Font_TextStyle(_ id: Int, _ tokens: RenderContext) -> Font.TextStyle {
    switch id {
    case 1: return Font.TextStyle.callout
    case 2: return Font.TextStyle.caption
    case 3: return Font.TextStyle.caption2
    case 4: return Font.TextStyle.footnote
    case 5: return Font.TextStyle.headline
    case 6: return Font.TextStyle.largeTitle
    case 7: return Font.TextStyle.subheadline
    case 8: return Font.TextStyle.title
    case 9: return Font.TextStyle.title2
    case 10: return Font.TextStyle.title3
    default: return Font.TextStyle.body
    }
}

@MainActor
func value_Font_Weight(_ id: Int, _ tokens: RenderContext) -> Font.Weight {
    switch id {
    case 1: return Font.Weight.bold
    case 2: return Font.Weight.heavy
    case 3: return Font.Weight.light
    case 4: return Font.Weight.medium
    case 5: return Font.Weight.regular
    case 6: return Font.Weight.semibold
    case 7: return Font.Weight.thin
    case 8: return Font.Weight.ultraLight
    default: return Font.Weight.black
    }
}

@MainActor
func value_Font_Width(_ id: Int, _ tokens: RenderContext) -> Font.Width {
    switch id {
    case 1: return Font.Width.condensed
    case 2: return Font.Width.expanded
    case 3: return Font.Width.standard
    default: return Font.Width.compressed
    }
}

@available(macOS 27.0, iOS 27.0, *)
@MainActor
func value_GestureInputKinds(_ id: Int, _ tokens: RenderContext) -> GestureInputKinds {
    switch id {
    case 1: return GestureInputKinds.directTouch
    case 2: return GestureInputKinds.indirectTouch
    case 3: return GestureInputKinds.pencil
    case 4: return GestureInputKinds.pointer
    default: return GestureInputKinds.all
    }
}

@MainActor
func value_Glass(_ id: Int, _ tokens: RenderContext) -> Glass {
    switch id {
    case 1: return Glass.identity
    case 2: return Glass.regular
    default: return Glass.clear
    }
}

@MainActor
func value_GlassEffectTransition(_ id: Int, _ tokens: RenderContext) -> GlassEffectTransition {
    switch id {
    case 1: return GlassEffectTransition.matchedGeometry
    case 2: return GlassEffectTransition.materialize
    default: return GlassEffectTransition.identity
    }
}

@MainActor
func value_Gradient_ColorSpace(_ id: Int, _ tokens: RenderContext) -> Gradient.ColorSpace {
    switch id {
    case 1: return Gradient.ColorSpace.perceptual
    default: return Gradient.ColorSpace.device
    }
}

@MainActor
func value_HorizontalAlignment(_ id: Int, _ tokens: RenderContext) -> HorizontalAlignment {
    switch id {
    case 1: return HorizontalAlignment.leading
    case 2: return HorizontalAlignment.listRowSeparatorLeading
    case 3: return HorizontalAlignment.listRowSeparatorTrailing
    case 4: return HorizontalAlignment.trailing
    default: return HorizontalAlignment.center
    }
}

@MainActor
func value_HorizontalEdge(_ id: Int, _ tokens: RenderContext) -> HorizontalEdge {
    switch id {
    case 1: return HorizontalEdge.trailing
    default: return HorizontalEdge.leading
    }
}

#if os(iOS)
@MainActor
func value_HoverEffect(_ id: Int, _ tokens: RenderContext) -> HoverEffect {
    switch id {
    case 1: return HoverEffect.highlight
    case 2: return HoverEffect.lift
    default: return HoverEffect.automatic
    }
}
#endif

@MainActor
func value_Image_DynamicRange(_ id: Int, _ tokens: RenderContext) -> Image.DynamicRange {
    switch id {
    case 1: return Image.DynamicRange.high
    case 2: return Image.DynamicRange.standard
    default: return Image.DynamicRange.constrainedHigh
    }
}

@MainActor
func value_Image_Interpolation(_ id: Int, _ tokens: RenderContext) -> Image.Interpolation {
    switch id {
    case 1: return Image.Interpolation.low
    case 2: return Image.Interpolation.medium
    case 3: return Image.Interpolation.none
    default: return Image.Interpolation.high
    }
}

@MainActor
func value_Image_ResizingMode(_ id: Int, _ tokens: RenderContext) -> Image.ResizingMode {
    switch id {
    case 1: return Image.ResizingMode.tile
    default: return Image.ResizingMode.stretch
    }
}

@MainActor
func value_Image_Scale(_ id: Int, _ tokens: RenderContext) -> Image.Scale {
    switch id {
    case 1: return Image.Scale.medium
    case 2: return Image.Scale.small
    default: return Image.Scale.large
    }
}

@MainActor
func value_Image_TemplateRenderingMode(_ id: Int, _ tokens: RenderContext) -> Image.TemplateRenderingMode {
    switch id {
    case 1: return Image.TemplateRenderingMode.template
    default: return Image.TemplateRenderingMode.original
    }
}

@MainActor
func value_InterpolationMethod(_ id: Int, _ tokens: RenderContext) -> InterpolationMethod {
    switch id {
    case 1: return InterpolationMethod.catmullRom
    case 2: return InterpolationMethod.linear
    case 3: return InterpolationMethod.monotone
    case 4: return InterpolationMethod.stepCenter
    case 5: return InterpolationMethod.stepEnd
    case 6: return InterpolationMethod.stepStart
    default: return InterpolationMethod.cardinal
    }
}

@MainActor
func value_LayoutDirectionBehavior(_ id: Int, _ tokens: RenderContext) -> LayoutDirectionBehavior {
    switch id {
    case 1: return LayoutDirectionBehavior.mirrors
    default: return LayoutDirectionBehavior.fixed
    }
}

@MainActor
func value_ListItemTint(_ id: Int, _ tokens: RenderContext) -> ListItemTint {
    switch id {
    default: return ListItemTint.monochrome
    }
}

#if os(iOS)
@MainActor
func value_ListSectionSpacing(_ id: Int, _ tokens: RenderContext) -> ListSectionSpacing {
    switch id {
    case 1: return ListSectionSpacing.compact
    default: return ListSectionSpacing.`default`
    }
}
#endif

@MainActor
func value_MarkDimension(_ id: Int, _ tokens: RenderContext) -> MarkDimension {
    switch id {
    default: return MarkDimension.automatic
    }
}

@MainActor
func value_MarkStackingMethod(_ id: Int, _ tokens: RenderContext) -> MarkStackingMethod {
    switch id {
    case 1: return MarkStackingMethod.normalized
    case 2: return MarkStackingMethod.standard
    case 3: return MarkStackingMethod.unstacked
    default: return MarkStackingMethod.center
    }
}

@MainActor
func value_MaterialActiveAppearance(_ id: Int, _ tokens: RenderContext) -> MaterialActiveAppearance {
    switch id {
    case 1: return MaterialActiveAppearance.automatic
#if os(macOS)
    case 2: return MaterialActiveAppearance.inactive
#endif
    case 3: return MaterialActiveAppearance.matchWindow
    default: return MaterialActiveAppearance.active
    }
}

@MainActor
func value_MenuActionDismissBehavior(_ id: Int, _ tokens: RenderContext) -> MenuActionDismissBehavior {
    switch id {
#if os(iOS)
    case 1: return MenuActionDismissBehavior.disabled
#endif
    case 2: return MenuActionDismissBehavior.enabled
    default: return MenuActionDismissBehavior.automatic
    }
}

@MainActor
func value_MenuOrder(_ id: Int, _ tokens: RenderContext) -> MenuOrder {
    switch id {
    case 1: return MenuOrder.fixed
#if os(iOS)
    case 2: return MenuOrder.priority
#endif
    default: return MenuOrder.automatic
    }
}

#if os(iOS)
@MainActor
func value_NavigationBarItem_TitleDisplayMode(_ id: Int, _ tokens: RenderContext) -> NavigationBarItem.TitleDisplayMode {
    switch id {
    case 1: return NavigationBarItem.TitleDisplayMode.inline
    case 2: return NavigationBarItem.TitleDisplayMode.large
    default: return NavigationBarItem.TitleDisplayMode.automatic
    }
}
#endif

@MainActor
func value_PaletteSelectionEffect(_ id: Int, _ tokens: RenderContext) -> PaletteSelectionEffect {
    switch id {
    case 1: return PaletteSelectionEffect.custom
    default: return PaletteSelectionEffect.automatic
    }
}

@MainActor
func value_PinnedScrollableViews(_ id: Int, _ tokens: RenderContext) -> PinnedScrollableViews {
    switch id {
    case 1: return PinnedScrollableViews.sectionHeaders
    default: return PinnedScrollableViews.sectionFooters
    }
}

#if os(macOS)
@MainActor
func value_PointerStyle(_ id: Int, _ tokens: RenderContext) -> PointerStyle {
    switch id {
    case 1: return PointerStyle.columnResize
    case 2: return PointerStyle.grabActive
    case 3: return PointerStyle.grabIdle
    case 4: return PointerStyle.horizontalText
    case 5: return PointerStyle.link
    case 6: return PointerStyle.rectSelection
    case 7: return PointerStyle.rowResize
    case 8: return PointerStyle.verticalText
    case 9: return PointerStyle.zoomIn
    case 10: return PointerStyle.zoomOut
    default: return PointerStyle.`default`
    }
}
#endif

#if os(iOS)
@MainActor
func value_PresentationDetent(_ id: Int, _ tokens: RenderContext) -> PresentationDetent {
    switch id {
    case 1: return PresentationDetent.medium
    default: return PresentationDetent.large
    }
}
#endif

@MainActor
func value_Prominence(_ id: Int, _ tokens: RenderContext) -> Prominence {
    switch id {
    case 1: return Prominence.standard
    default: return Prominence.increased
    }
}

@MainActor
func value_RedactionReasons(_ id: Int, _ tokens: RenderContext) -> RedactionReasons {
    switch id {
    case 1: return RedactionReasons.placeholder
    case 2: return RedactionReasons.privacy
    default: return RedactionReasons.invalidated
    }
}

@MainActor
func value_RoundedCornerStyle(_ id: Int, _ tokens: RenderContext) -> RoundedCornerStyle {
    switch id {
    case 1: return RoundedCornerStyle.continuous
    default: return RoundedCornerStyle.circular
    }
}

@MainActor
func value_SafeAreaRegions(_ id: Int, _ tokens: RenderContext) -> SafeAreaRegions {
    switch id {
    case 1: return SafeAreaRegions.container
    case 2: return SafeAreaRegions.keyboard
    default: return SafeAreaRegions.all
    }
}

@MainActor
func value_ScenePadding(_ id: Int, _ tokens: RenderContext) -> ScenePadding {
    switch id {
    default: return ScenePadding.minimum
    }
}

@MainActor
func value_ScrollAnchorRole(_ id: Int, _ tokens: RenderContext) -> ScrollAnchorRole {
    switch id {
    case 1: return ScrollAnchorRole.initialOffset
    case 2: return ScrollAnchorRole.sizeChanges
    default: return ScrollAnchorRole.alignment
    }
}

@MainActor
func value_ScrollBounceBehavior(_ id: Int, _ tokens: RenderContext) -> ScrollBounceBehavior {
    switch id {
    case 1: return ScrollBounceBehavior.automatic
    case 2: return ScrollBounceBehavior.basedOnSize
    default: return ScrollBounceBehavior.always
    }
}

@MainActor
func value_ScrollDismissesKeyboardMode(_ id: Int, _ tokens: RenderContext) -> ScrollDismissesKeyboardMode {
    switch id {
    case 1: return ScrollDismissesKeyboardMode.immediately
    case 2: return ScrollDismissesKeyboardMode.interactively
    case 3: return ScrollDismissesKeyboardMode.never
    default: return ScrollDismissesKeyboardMode.automatic
    }
}

@MainActor
func value_ScrollEdgeEffectStyle(_ id: Int, _ tokens: RenderContext) -> ScrollEdgeEffectStyle {
    switch id {
    case 1: return ScrollEdgeEffectStyle.hard
    case 2: return ScrollEdgeEffectStyle.soft
    default: return ScrollEdgeEffectStyle.automatic
    }
}

@MainActor
func value_ScrollIndicatorVisibility(_ id: Int, _ tokens: RenderContext) -> ScrollIndicatorVisibility {
    switch id {
    case 1: return ScrollIndicatorVisibility.hidden
    case 2: return ScrollIndicatorVisibility.never
    case 3: return ScrollIndicatorVisibility.visible
    default: return ScrollIndicatorVisibility.automatic
    }
}

@MainActor
func value_ShapeStyleColor(_ id: Int, _ tokens: RenderContext) -> Color {
    switch id {
    case 1: return tokens.color("blue") ?? Color.blue
    case 2: return tokens.color("brown") ?? Color.brown
    case 3: return tokens.color("clear") ?? Color.clear
    case 4: return tokens.color("cyan") ?? Color.cyan
    case 5: return tokens.color("gray") ?? Color.gray
    case 6: return tokens.color("green") ?? Color.green
    case 7: return tokens.color("indigo") ?? Color.indigo
    case 8: return tokens.color("mint") ?? Color.mint
    case 9: return tokens.color("orange") ?? Color.orange
    case 10: return tokens.color("pink") ?? Color.pink
    case 11: return tokens.color("purple") ?? Color.purple
    case 12: return tokens.color("red") ?? Color.red
    case 13: return tokens.color("teal") ?? Color.teal
    case 14: return tokens.color("white") ?? Color.white
    case 15: return tokens.color("yellow") ?? Color.yellow
    default: return tokens.color("black") ?? Color.black
    }
}

@MainActor
func value_Spring(_ id: Int, _ tokens: RenderContext) -> Spring {
    switch id {
    case 1: return Spring.smooth
    case 2: return Spring.snappy
    default: return Spring.bouncy
    }
}

@MainActor
func value_SpringLoadingBehavior(_ id: Int, _ tokens: RenderContext) -> SpringLoadingBehavior {
    switch id {
    case 1: return SpringLoadingBehavior.disabled
    case 2: return SpringLoadingBehavior.enabled
    default: return SpringLoadingBehavior.automatic
    }
}

@MainActor
func value_SubmitLabel(_ id: Int, _ tokens: RenderContext) -> SubmitLabel {
    switch id {
    case 1: return SubmitLabel.done
    case 2: return SubmitLabel.go
    case 3: return SubmitLabel.join
    case 4: return SubmitLabel.next
    case 5: return SubmitLabel.`return`
    case 6: return SubmitLabel.route
    case 7: return SubmitLabel.search
    case 8: return SubmitLabel.send
    default: return SubmitLabel.`continue`
    }
}

@MainActor
func value_SubmitTriggers(_ id: Int, _ tokens: RenderContext) -> SubmitTriggers {
    switch id {
    case 1: return SubmitTriggers.text
    default: return SubmitTriggers.search
    }
}

@MainActor
func value_SymbolColorRenderingMode(_ id: Int, _ tokens: RenderContext) -> SymbolColorRenderingMode {
    switch id {
    case 1: return SymbolColorRenderingMode.gradient
    default: return SymbolColorRenderingMode.flat
    }
}

@MainActor
func value_SymbolRenderingMode(_ id: Int, _ tokens: RenderContext) -> SymbolRenderingMode {
    switch id {
    case 1: return SymbolRenderingMode.monochrome
    case 2: return SymbolRenderingMode.multicolor
    case 3: return SymbolRenderingMode.palette
    default: return SymbolRenderingMode.hierarchical
    }
}

@MainActor
func value_SymbolVariableValueMode(_ id: Int, _ tokens: RenderContext) -> SymbolVariableValueMode {
    switch id {
    case 1: return SymbolVariableValueMode.draw
    default: return SymbolVariableValueMode.color
    }
}

@MainActor
func value_SymbolVariants(_ id: Int, _ tokens: RenderContext) -> SymbolVariants {
    switch id {
    case 1: return SymbolVariants.fill
    case 2: return SymbolVariants.none
    case 3: return SymbolVariants.rectangle
    case 4: return SymbolVariants.slash
    case 5: return SymbolVariants.square
    default: return SymbolVariants.circle
    }
}

@MainActor
func value_Text_AlignmentStrategy(_ id: Int, _ tokens: RenderContext) -> Text.AlignmentStrategy {
    switch id {
    case 1: return Text.AlignmentStrategy.layoutBased
    case 2: return Text.AlignmentStrategy.writingDirectionBased
    default: return Text.AlignmentStrategy.`default`
    }
}

@MainActor
func value_Text_Case(_ id: Int, _ tokens: RenderContext) -> Text.Case {
    switch id {
    case 1: return Text.Case.uppercase
    default: return Text.Case.lowercase
    }
}

@MainActor
func value_Text_LineStyle_Pattern(_ id: Int, _ tokens: RenderContext) -> Text.LineStyle.Pattern {
    switch id {
    case 1: return Text.LineStyle.Pattern.dashDot
    case 2: return Text.LineStyle.Pattern.dashDotDot
    case 3: return Text.LineStyle.Pattern.dot
    case 4: return Text.LineStyle.Pattern.solid
    default: return Text.LineStyle.Pattern.dash
    }
}

@MainActor
func value_Text_Scale(_ id: Int, _ tokens: RenderContext) -> Text.Scale {
    switch id {
    case 1: return Text.Scale.secondary
    default: return Text.Scale.`default`
    }
}

@MainActor
func value_Text_TruncationMode(_ id: Int, _ tokens: RenderContext) -> Text.TruncationMode {
    switch id {
    case 1: return Text.TruncationMode.middle
    case 2: return Text.TruncationMode.tail
    default: return Text.TruncationMode.head
    }
}

@MainActor
func value_Text_WritingDirectionStrategy(_ id: Int, _ tokens: RenderContext) -> Text.WritingDirectionStrategy {
    switch id {
    case 1: return Text.WritingDirectionStrategy.`default`
    case 2: return Text.WritingDirectionStrategy.layoutBased
    default: return Text.WritingDirectionStrategy.contentBased
    }
}

@MainActor
func value_TextAlignment(_ id: Int, _ tokens: RenderContext) -> TextAlignment {
    switch id {
    case 1: return TextAlignment.leading
    case 2: return TextAlignment.trailing
    default: return TextAlignment.center
    }
}

#if os(iOS)
@MainActor
func value_TextInputAutocapitalization(_ id: Int, _ tokens: RenderContext) -> TextInputAutocapitalization {
    switch id {
    case 1: return TextInputAutocapitalization.never
    case 2: return TextInputAutocapitalization.sentences
    case 3: return TextInputAutocapitalization.words
    default: return TextInputAutocapitalization.characters
    }
}
#endif

@available(macOS 27.0, iOS 27.0, *)
@MainActor
func value_TextInputBorderShape(_ id: Int, _ tokens: RenderContext) -> TextInputBorderShape {
    switch id {
    case 1: return TextInputBorderShape.capsule
    case 2: return TextInputBorderShape.roundedRectangle
    default: return TextInputBorderShape.automatic
    }
}

#if os(iOS)
@MainActor
func value_TextInputDictationBehavior(_ id: Int, _ tokens: RenderContext) -> TextInputDictationBehavior {
    switch id {
    default: return TextInputDictationBehavior.automatic
    }
}
#endif

@MainActor
func value_TextInputFormattingControlPlacement_Set(_ id: Int, _ tokens: RenderContext) -> TextInputFormattingControlPlacement.Set {
    switch id {
    case 1: return TextInputFormattingControlPlacement.Set.all
    case 2: return TextInputFormattingControlPlacement.Set.contextMenu
    case 3: return TextInputFormattingControlPlacement.Set.`default`
#if os(macOS)
    case 4: return TextInputFormattingControlPlacement.Set.fontPanel
#endif
#if os(iOS)
    case 5: return TextInputFormattingControlPlacement.Set.inputAssistant
#endif
#if os(macOS)
    case 0: return TextInputFormattingControlPlacement.Set.accessoryBar
#endif
    default: return TextInputFormattingControlPlacement.Set.all
    }
}

@MainActor
func value_TextSelectionAffinity(_ id: Int, _ tokens: RenderContext) -> TextSelectionAffinity {
    switch id {
    case 1: return TextSelectionAffinity.downstream
    case 2: return TextSelectionAffinity.upstream
    default: return TextSelectionAffinity.automatic
    }
}

@MainActor
func value_TypesettingLanguage(_ id: Int, _ tokens: RenderContext) -> TypesettingLanguage {
    switch id {
    default: return TypesettingLanguage.automatic
    }
}

@MainActor
func value_UnitCurve(_ id: Int, _ tokens: RenderContext) -> UnitCurve {
    switch id {
    case 1: return UnitCurve.circularEaseInOut
    case 2: return UnitCurve.circularEaseOut
    case 3: return UnitCurve.easeIn
    case 4: return UnitCurve.easeInOut
    case 5: return UnitCurve.easeOut
    case 6: return UnitCurve.linear
    default: return UnitCurve.circularEaseIn
    }
}

@MainActor
func value_UnitPoint(_ id: Int, _ tokens: RenderContext) -> UnitPoint {
    switch id {
    case 1: return UnitPoint.bottomLeading
    case 2: return UnitPoint.bottomTrailing
    case 3: return UnitPoint.center
    case 4: return UnitPoint.leading
    case 5: return UnitPoint.top
    case 6: return UnitPoint.topLeading
    case 7: return UnitPoint.topTrailing
    case 8: return UnitPoint.trailing
    case 9: return UnitPoint.zero
    default: return UnitPoint.bottom
    }
}

@MainActor
func value_VerticalAlignment(_ id: Int, _ tokens: RenderContext) -> VerticalAlignment {
    switch id {
    case 1: return VerticalAlignment.center
    case 2: return VerticalAlignment.firstTextBaseline
    case 3: return VerticalAlignment.lastTextBaseline
    case 4: return VerticalAlignment.top
    default: return VerticalAlignment.bottom
    }
}

@MainActor
func value_VerticalEdge(_ id: Int, _ tokens: RenderContext) -> VerticalEdge {
    switch id {
    case 1: return VerticalEdge.top
    default: return VerticalEdge.bottom
    }
}

@MainActor
func value_VerticalEdge_Set(_ id: Int, _ tokens: RenderContext) -> VerticalEdge.Set {
    switch id {
    case 1: return VerticalEdge.Set.bottom
    case 2: return VerticalEdge.Set.top
    default: return VerticalEdge.Set.all
    }
}

@MainActor
func value_Visibility(_ id: Int, _ tokens: RenderContext) -> Visibility {
    switch id {
    case 1: return Visibility.hidden
    case 2: return Visibility.visible
    default: return Visibility.automatic
    }
}

@MainActor
func value_WritingToolsBehavior(_ id: Int, _ tokens: RenderContext) -> WritingToolsBehavior {
    switch id {
    case 1: return WritingToolsBehavior.complete
    case 2: return WritingToolsBehavior.disabled
    case 3: return WritingToolsBehavior.limited
    default: return WritingToolsBehavior.automatic
    }
}

@MainActor
func valueArgument_AccessibilityActionCategory(_ argument: ViewArgument?, _ tokens: RenderContext) -> AccessibilityActionCategory? {
    switch argument {
    case .int(let id)?: return value_AccessibilityActionCategory(id, tokens)
    case .view(let node)?: return node.staticValue.map { value_AccessibilityActionCategory($0, tokens) }
    default: return nil
    }
}

@MainActor
func valueArgument_AccessibilityChildBehavior(_ argument: ViewArgument?, _ tokens: RenderContext) -> AccessibilityChildBehavior? {
    switch argument {
    case .int(let id)?: return value_AccessibilityChildBehavior(id, tokens)
    case .view(let node)?: return node.staticValue.map { value_AccessibilityChildBehavior($0, tokens) }
    default: return nil
    }
}

@MainActor
func valueArgument_AccessibilityHeadingLevel(_ argument: ViewArgument?, _ tokens: RenderContext) -> AccessibilityHeadingLevel? {
    switch argument {
    case .int(let id)?: return value_AccessibilityHeadingLevel(id, tokens)
    case .view(let node)?: return node.staticValue.map { value_AccessibilityHeadingLevel($0, tokens) }
    default: return nil
    }
}

@MainActor
func valueArgument_AccessibilityTextContentType(_ argument: ViewArgument?, _ tokens: RenderContext) -> AccessibilityTextContentType? {
    switch argument {
    case .int(let id)?: return value_AccessibilityTextContentType(id, tokens)
    case .view(let node)?: return node.staticValue.map { value_AccessibilityTextContentType($0, tokens) }
    default: return nil
    }
}

@MainActor
func valueArgument_AccessibilityTraits(_ argument: ViewArgument?, _ tokens: RenderContext) -> AccessibilityTraits? {
    switch argument {
    case .int(let id)?: return value_AccessibilityTraits(id, tokens)
    case .view(let node)?: return node.staticValue.map { value_AccessibilityTraits($0, tokens) }
    default: return nil
    }
}

#if os(iOS)
@MainActor
func valueArgument_AdaptableTabBarPlacement(_ argument: ViewArgument?, _ tokens: RenderContext) -> AdaptableTabBarPlacement? {
    switch argument {
    case .int(let id)?: return value_AdaptableTabBarPlacement(id, tokens)
    case .view(let node)?: return node.staticValue.map { value_AdaptableTabBarPlacement($0, tokens) }
    default: return nil
    }
}
#endif

@MainActor
func valueArgument_Alignment(_ argument: ViewArgument?, _ tokens: RenderContext) -> Alignment? {
    switch argument {
    case .int(let id)?: return value_Alignment(id, tokens)
    case .view(let node)?: return node.staticValue.map { value_Alignment($0, tokens) }
    default: return nil
    }
}

#if os(macOS)
@MainActor
func valueArgument_AlternatingRowBackgroundBehavior(_ argument: ViewArgument?, _ tokens: RenderContext) -> AlternatingRowBackgroundBehavior? {
    switch argument {
    case .int(let id)?: return value_AlternatingRowBackgroundBehavior(id, tokens)
    case .view(let node)?: return node.staticValue.map { value_AlternatingRowBackgroundBehavior($0, tokens) }
    default: return nil
    }
}
#endif

@MainActor
func valueArgument_Angle(_ argument: ViewArgument?, _ tokens: RenderContext) -> Angle? {
    switch argument {
    case .int(let id)?: return value_Angle(id, tokens)
    case .view(let node)?: return valueNode_Angle(node, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_AngularGradient(_ argument: ViewArgument?, _ tokens: RenderContext) -> AngularGradient? {
    switch argument {
    case .view(let node)?: return valueNode_AngularGradient(node, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_Animation(_ argument: ViewArgument?, _ tokens: RenderContext) -> Animation? {
    switch argument {
    case .int(let id)?: return value_Animation(id, tokens)
    case .view(let node)?: return valueNode_Animation(node, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_AnnotationOverflowResolution(_ argument: ViewArgument?, _ tokens: RenderContext) -> AnnotationOverflowResolution? {
    switch argument {
    case .int(let id)?: return value_AnnotationOverflowResolution(id, tokens)
    case .view(let node)?: return node.staticValue.map { value_AnnotationOverflowResolution($0, tokens) }
    default: return nil
    }
}

@MainActor
func valueArgument_AnnotationPosition(_ argument: ViewArgument?, _ tokens: RenderContext) -> AnnotationPosition? {
    switch argument {
    case .int(let id)?: return value_AnnotationPosition(id, tokens)
    case .view(let node)?: return node.staticValue.map { value_AnnotationPosition($0, tokens) }
    default: return nil
    }
}

@MainActor
func valueArgument_AnyShapeStyleValue(_ argument: ViewArgument?, _ tokens: RenderContext) -> AnyShapeStyle? {
    switch argument {
    case .int(let id)?: return value_AnyShapeStyleValue(id, tokens)
    case .view(let node)?: return valueNode_Color(node, tokens).map(AnyShapeStyle.init) ?? styleNode(node, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_AnyTransition(_ argument: ViewArgument?, _ tokens: RenderContext) -> AnyTransition? {
    switch argument {
    case .int(let id)?: return value_AnyTransition(id, tokens)
    case .view(let node)?: return valueNode_AnyTransition(node, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_Axis(_ argument: ViewArgument?, _ tokens: RenderContext) -> Axis? {
    switch argument {
    case .int(let id)?: return value_Axis(id, tokens)
    case .view(let node)?: return node.staticValue.map { value_Axis($0, tokens) }
    default: return nil
    }
}

@MainActor
func valueArgument_Axis_Set(_ argument: ViewArgument?, _ tokens: RenderContext) -> Axis.Set? {
    switch argument {
    case .int(let id)?: return value_Axis_Set(id, tokens)
    case .view(let node)? where node.api == optionSetAPI:
        return Axis.Set(node.views(0).compactMap { valueArgument_Axis_Set(.view($0), tokens) })
    case .view(let node)?: return node.staticValue.map { value_Axis_Set($0, tokens) }
    default: return nil
    }
}

@MainActor
func valueArgument_BadgeProminence(_ argument: ViewArgument?, _ tokens: RenderContext) -> BadgeProminence? {
    switch argument {
    case .int(let id)?: return value_BadgeProminence(id, tokens)
    case .view(let node)?: return node.staticValue.map { value_BadgeProminence($0, tokens) }
    default: return nil
    }
}

@MainActor
func valueArgument_BlendMode(_ argument: ViewArgument?, _ tokens: RenderContext) -> BlendMode? {
    switch argument {
    case .int(let id)?: return value_BlendMode(id, tokens)
    case .view(let node)?: return node.staticValue.map { value_BlendMode($0, tokens) }
    default: return nil
    }
}

@MainActor
func valueArgument_ButtonBorderShape(_ argument: ViewArgument?, _ tokens: RenderContext) -> ButtonBorderShape? {
    switch argument {
    case .int(let id)?: return value_ButtonBorderShape(id, tokens)
    case .view(let node)?: return node.staticValue.map { value_ButtonBorderShape($0, tokens) }
    default: return nil
    }
}

@MainActor
func valueArgument_ButtonRepeatBehavior(_ argument: ViewArgument?, _ tokens: RenderContext) -> ButtonRepeatBehavior? {
    switch argument {
    case .int(let id)?: return value_ButtonRepeatBehavior(id, tokens)
    case .view(let node)?: return node.staticValue.map { value_ButtonRepeatBehavior($0, tokens) }
    default: return nil
    }
}

@MainActor
func valueArgument_ButtonRole(_ argument: ViewArgument?, _ tokens: RenderContext) -> ButtonRole? {
    switch argument {
    case .int(let id)?: return value_ButtonRole(id, tokens)
    case .view(let node)?: return node.staticValue.map { value_ButtonRole($0, tokens) }
    default: return nil
    }
}

@MainActor
func valueArgument_ButtonSizing(_ argument: ViewArgument?, _ tokens: RenderContext) -> ButtonSizing? {
    switch argument {
    case .int(let id)?: return value_ButtonSizing(id, tokens)
    case .view(let node)?: return node.staticValue.map { value_ButtonSizing($0, tokens) }
    default: return nil
    }
}

@MainActor
func valueArgument_Chart3DCameraProjection(_ argument: ViewArgument?, _ tokens: RenderContext) -> Chart3DCameraProjection? {
    switch argument {
    case .int(let id)?: return value_Chart3DCameraProjection(id, tokens)
    case .view(let node)?: return node.staticValue.map { value_Chart3DCameraProjection($0, tokens) }
    default: return nil
    }
}

@MainActor
func valueArgument_Chart3DPose(_ argument: ViewArgument?, _ tokens: RenderContext) -> Chart3DPose? {
    switch argument {
    case .int(let id)?: return value_Chart3DPose(id, tokens)
    case .view(let node)?: return node.staticValue.map { value_Chart3DPose($0, tokens) }
    default: return nil
    }
}

@MainActor
func valueArgument_Color(_ argument: ViewArgument?, _ tokens: RenderContext) -> Color? {
    switch argument {
    case .int(let id)?: return value_Color(id, tokens)
    case .view(let node)?: return valueNode_Color(node, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_Color_RGBColorSpace(_ argument: ViewArgument?, _ tokens: RenderContext) -> Color.RGBColorSpace? {
    switch argument {
    case .int(let id)?: return value_Color_RGBColorSpace(id, tokens)
    case .view(let node)?: return node.staticValue.map { value_Color_RGBColorSpace($0, tokens) }
    default: return nil
    }
}

@MainActor
func valueArgument_ColorRenderingMode(_ argument: ViewArgument?, _ tokens: RenderContext) -> ColorRenderingMode? {
    switch argument {
    case .int(let id)?: return value_ColorRenderingMode(id, tokens)
    case .view(let node)?: return node.staticValue.map { value_ColorRenderingMode($0, tokens) }
    default: return nil
    }
}

@MainActor
func valueArgument_ColorScheme(_ argument: ViewArgument?, _ tokens: RenderContext) -> ColorScheme? {
    switch argument {
    case .int(let id)?: return value_ColorScheme(id, tokens)
    case .view(let node)?: return node.staticValue.map { value_ColorScheme($0, tokens) }
    default: return nil
    }
}

@MainActor
func valueArgument_ColorStyleValue(_ argument: ViewArgument?, _ tokens: RenderContext) -> AnyShapeStyle? {
    switch argument {
    case .int(let id)?: return value_ColorStyleValue(id, tokens)
    case .view(let node)?: return valueNode_Color(node, tokens).map(AnyShapeStyle.init)
    default: return nil
    }
}

@available(macOS 27.1, iOS 27.1, *)
@MainActor
func valueArgument_ContentMarginGuide(_ argument: ViewArgument?, _ tokens: RenderContext) -> ContentMarginGuide? {
    switch argument {
    case .int(let id)?: return value_ContentMarginGuide(id, tokens)
    case .view(let node)?: return node.staticValue.map { value_ContentMarginGuide($0, tokens) }
    default: return nil
    }
}

@MainActor
func valueArgument_ContentMarginPlacement(_ argument: ViewArgument?, _ tokens: RenderContext) -> ContentMarginPlacement? {
    switch argument {
    case .int(let id)?: return value_ContentMarginPlacement(id, tokens)
    case .view(let node)?: return node.staticValue.map { value_ContentMarginPlacement($0, tokens) }
    default: return nil
    }
}

@MainActor
func valueArgument_ContentMode(_ argument: ViewArgument?, _ tokens: RenderContext) -> ContentMode? {
    switch argument {
    case .int(let id)?: return value_ContentMode(id, tokens)
    case .view(let node)?: return node.staticValue.map { value_ContentMode($0, tokens) }
    default: return nil
    }
}

@MainActor
func valueArgument_ContentShapeKinds(_ argument: ViewArgument?, _ tokens: RenderContext) -> ContentShapeKinds? {
    switch argument {
    case .int(let id)?: return value_ContentShapeKinds(id, tokens)
    case .view(let node)? where node.api == optionSetAPI:
        return ContentShapeKinds(node.views(0).compactMap { valueArgument_ContentShapeKinds(.view($0), tokens) })
    case .view(let node)?: return node.staticValue.map { value_ContentShapeKinds($0, tokens) }
    default: return nil
    }
}

#if os(iOS)
@MainActor
func valueArgument_ContentToolbarPlacement(_ argument: ViewArgument?, _ tokens: RenderContext) -> ContentToolbarPlacement? {
    switch argument {
    case .int(let id)?: return value_ContentToolbarPlacement(id, tokens)
    case .view(let node)?: return node.staticValue.map { value_ContentToolbarPlacement($0, tokens) }
    default: return nil
    }
}
#endif

@MainActor
func valueArgument_ContentTransition(_ argument: ViewArgument?, _ tokens: RenderContext) -> ContentTransition? {
    switch argument {
    case .int(let id)?: return value_ContentTransition(id, tokens)
    case .view(let node)?: return valueNode_ContentTransition(node, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_ControlSize(_ argument: ViewArgument?, _ tokens: RenderContext) -> ControlSize? {
    switch argument {
    case .int(let id)?: return value_ControlSize(id, tokens)
    case .view(let node)?: return node.staticValue.map { value_ControlSize($0, tokens) }
    default: return nil
    }
}

#if os(macOS)
@MainActor
func valueArgument_DialogSeverity(_ argument: ViewArgument?, _ tokens: RenderContext) -> DialogSeverity? {
    switch argument {
    case .int(let id)?: return value_DialogSeverity(id, tokens)
    case .view(let node)?: return node.staticValue.map { value_DialogSeverity($0, tokens) }
    default: return nil
    }
}
#endif

#if os(macOS)
@MainActor
func valueArgument_DragDropPreviewsFormation(_ argument: ViewArgument?, _ tokens: RenderContext) -> DragDropPreviewsFormation? {
    switch argument {
    case .int(let id)?: return value_DragDropPreviewsFormation(id, tokens)
    case .view(let node)?: return node.staticValue.map { value_DragDropPreviewsFormation($0, tokens) }
    default: return nil
    }
}
#endif

@MainActor
func valueArgument_DynamicTypeSize(_ argument: ViewArgument?, _ tokens: RenderContext) -> DynamicTypeSize? {
    switch argument {
    case .int(let id)?: return value_DynamicTypeSize(id, tokens)
    case .view(let node)?: return node.staticValue.map { value_DynamicTypeSize($0, tokens) }
    default: return nil
    }
}

@MainActor
func valueArgument_Edge(_ argument: ViewArgument?, _ tokens: RenderContext) -> Edge? {
    switch argument {
    case .int(let id)?: return value_Edge(id, tokens)
    case .view(let node)?: return node.staticValue.map { value_Edge($0, tokens) }
    default: return nil
    }
}

@MainActor
func valueArgument_Edge_Corner_Style(_ argument: ViewArgument?, _ tokens: RenderContext) -> Edge.Corner.Style? {
    switch argument {
    case .int(let id)?: return value_Edge_Corner_Style(id, tokens)
    case .view(let node)?: return node.staticValue.map { value_Edge_Corner_Style($0, tokens) }
    default: return nil
    }
}

@MainActor
func valueArgument_Edge_Set(_ argument: ViewArgument?, _ tokens: RenderContext) -> Edge.Set? {
    switch argument {
    case .int(let id)?: return value_Edge_Set(id, tokens)
    case .view(let node)? where node.api == optionSetAPI:
        return Edge.Set(node.views(0).compactMap { valueArgument_Edge_Set(.view($0), tokens) })
    case .view(let node)?: return node.staticValue.map { value_Edge_Set($0, tokens) }
    default: return nil
    }
}

@MainActor
func valueArgument_EdgeInsets(_ argument: ViewArgument?, _ tokens: RenderContext) -> EdgeInsets? {
    switch argument {
    case .view(let node)?: return valueNode_EdgeInsets(node, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_EllipticalGradient(_ argument: ViewArgument?, _ tokens: RenderContext) -> EllipticalGradient? {
    switch argument {
    case .view(let node)?: return valueNode_EllipticalGradient(node, tokens)
    default: return nil
    }
}

#if os(macOS)
@MainActor
func valueArgument_EventModifiers(_ argument: ViewArgument?, _ tokens: RenderContext) -> EventModifiers? {
    switch argument {
    case .int(let id)?: return value_EventModifiers(id, tokens)
    case .view(let node)? where node.api == optionSetAPI:
        return EventModifiers(node.views(0).compactMap { valueArgument_EventModifiers(.view($0), tokens) })
    case .view(let node)?: return node.staticValue.map { value_EventModifiers($0, tokens) }
    default: return nil
    }
}
#endif

@MainActor
func valueArgument_FileDialogBrowserOptions(_ argument: ViewArgument?, _ tokens: RenderContext) -> FileDialogBrowserOptions? {
    switch argument {
    case .int(let id)?: return value_FileDialogBrowserOptions(id, tokens)
    case .view(let node)? where node.api == optionSetAPI:
        return FileDialogBrowserOptions(node.views(0).compactMap { valueArgument_FileDialogBrowserOptions(.view($0), tokens) })
    case .view(let node)?: return node.staticValue.map { value_FileDialogBrowserOptions($0, tokens) }
    default: return nil
    }
}

@MainActor
func valueArgument_FocusInteractions(_ argument: ViewArgument?, _ tokens: RenderContext) -> FocusInteractions? {
    switch argument {
    case .int(let id)?: return value_FocusInteractions(id, tokens)
    case .view(let node)? where node.api == optionSetAPI:
        return FocusInteractions(node.views(0).compactMap { valueArgument_FocusInteractions(.view($0), tokens) })
    case .view(let node)?: return node.staticValue.map { value_FocusInteractions($0, tokens) }
    default: return nil
    }
}

@MainActor
func valueArgument_Font(_ argument: ViewArgument?, _ tokens: RenderContext) -> Font? {
    switch argument {
    case .int(let id)?: return value_Font(id, tokens)
    case .view(let node)?: return valueNode_Font(node, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_Font_Design(_ argument: ViewArgument?, _ tokens: RenderContext) -> Font.Design? {
    switch argument {
    case .int(let id)?: return value_Font_Design(id, tokens)
    case .view(let node)?: return node.staticValue.map { value_Font_Design($0, tokens) }
    default: return nil
    }
}

@MainActor
func valueArgument_Font_Leading(_ argument: ViewArgument?, _ tokens: RenderContext) -> Font.Leading? {
    switch argument {
    case .int(let id)?: return value_Font_Leading(id, tokens)
    case .view(let node)?: return node.staticValue.map { value_Font_Leading($0, tokens) }
    default: return nil
    }
}

@MainActor
func valueArgument_Font_TextStyle(_ argument: ViewArgument?, _ tokens: RenderContext) -> Font.TextStyle? {
    switch argument {
    case .int(let id)?: return value_Font_TextStyle(id, tokens)
    case .view(let node)?: return node.staticValue.map { value_Font_TextStyle($0, tokens) }
    default: return nil
    }
}

@MainActor
func valueArgument_Font_Weight(_ argument: ViewArgument?, _ tokens: RenderContext) -> Font.Weight? {
    switch argument {
    case .int(let id)?: return value_Font_Weight(id, tokens)
    case .view(let node)?: return node.staticValue.map { value_Font_Weight($0, tokens) }
    default: return nil
    }
}

@MainActor
func valueArgument_Font_Width(_ argument: ViewArgument?, _ tokens: RenderContext) -> Font.Width? {
    switch argument {
    case .int(let id)?: return value_Font_Width(id, tokens)
    case .view(let node)?: return node.staticValue.map { value_Font_Width($0, tokens) }
    default: return nil
    }
}

@available(macOS 27.0, iOS 27.0, *)
@MainActor
func valueArgument_GestureInputKinds(_ argument: ViewArgument?, _ tokens: RenderContext) -> GestureInputKinds? {
    switch argument {
    case .int(let id)?: return value_GestureInputKinds(id, tokens)
    case .view(let node)? where node.api == optionSetAPI:
        return GestureInputKinds(node.views(0).compactMap { valueArgument_GestureInputKinds(.view($0), tokens) })
    case .view(let node)?: return node.staticValue.map { value_GestureInputKinds($0, tokens) }
    default: return nil
    }
}

@MainActor
func valueArgument_Glass(_ argument: ViewArgument?, _ tokens: RenderContext) -> Glass? {
    switch argument {
    case .int(let id)?: return value_Glass(id, tokens)
    case .view(let node)?: return node.staticValue.map { value_Glass($0, tokens) }
    default: return nil
    }
}

@MainActor
func valueArgument_GlassEffectTransition(_ argument: ViewArgument?, _ tokens: RenderContext) -> GlassEffectTransition? {
    switch argument {
    case .int(let id)?: return value_GlassEffectTransition(id, tokens)
    case .view(let node)?: return node.staticValue.map { value_GlassEffectTransition($0, tokens) }
    default: return nil
    }
}

@MainActor
func valueArgument_Gradient(_ argument: ViewArgument?, _ tokens: RenderContext) -> Gradient? {
    switch argument {
    case .view(let node)?: return valueNode_Gradient(node, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_Gradient_ColorSpace(_ argument: ViewArgument?, _ tokens: RenderContext) -> Gradient.ColorSpace? {
    switch argument {
    case .int(let id)?: return value_Gradient_ColorSpace(id, tokens)
    case .view(let node)?: return node.staticValue.map { value_Gradient_ColorSpace($0, tokens) }
    default: return nil
    }
}

@MainActor
func valueArgument_GridItem(_ argument: ViewArgument?, _ tokens: RenderContext) -> GridItem? {
    switch argument {
    case .view(let node)?: return valueNode_GridItem(node, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_GridItem_Size(_ argument: ViewArgument?, _ tokens: RenderContext) -> GridItem.Size? {
    switch argument {
    case .view(let node)?: return valueNode_GridItem_Size(node, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_HorizontalAlignment(_ argument: ViewArgument?, _ tokens: RenderContext) -> HorizontalAlignment? {
    switch argument {
    case .int(let id)?: return value_HorizontalAlignment(id, tokens)
    case .view(let node)?: return node.staticValue.map { value_HorizontalAlignment($0, tokens) }
    default: return nil
    }
}

@MainActor
func valueArgument_HorizontalEdge(_ argument: ViewArgument?, _ tokens: RenderContext) -> HorizontalEdge? {
    switch argument {
    case .int(let id)?: return value_HorizontalEdge(id, tokens)
    case .view(let node)?: return node.staticValue.map { value_HorizontalEdge($0, tokens) }
    default: return nil
    }
}

#if os(iOS)
@MainActor
func valueArgument_HoverEffect(_ argument: ViewArgument?, _ tokens: RenderContext) -> HoverEffect? {
    switch argument {
    case .int(let id)?: return value_HoverEffect(id, tokens)
    case .view(let node)?: return node.staticValue.map { value_HoverEffect($0, tokens) }
    default: return nil
    }
}
#endif

@MainActor
func valueArgument_Image_DynamicRange(_ argument: ViewArgument?, _ tokens: RenderContext) -> Image.DynamicRange? {
    switch argument {
    case .int(let id)?: return value_Image_DynamicRange(id, tokens)
    case .view(let node)?: return node.staticValue.map { value_Image_DynamicRange($0, tokens) }
    default: return nil
    }
}

@MainActor
func valueArgument_Image_Interpolation(_ argument: ViewArgument?, _ tokens: RenderContext) -> Image.Interpolation? {
    switch argument {
    case .int(let id)?: return value_Image_Interpolation(id, tokens)
    case .view(let node)?: return node.staticValue.map { value_Image_Interpolation($0, tokens) }
    default: return nil
    }
}

@MainActor
func valueArgument_Image_ResizingMode(_ argument: ViewArgument?, _ tokens: RenderContext) -> Image.ResizingMode? {
    switch argument {
    case .int(let id)?: return value_Image_ResizingMode(id, tokens)
    case .view(let node)?: return node.staticValue.map { value_Image_ResizingMode($0, tokens) }
    default: return nil
    }
}

@MainActor
func valueArgument_Image_Scale(_ argument: ViewArgument?, _ tokens: RenderContext) -> Image.Scale? {
    switch argument {
    case .int(let id)?: return value_Image_Scale(id, tokens)
    case .view(let node)?: return node.staticValue.map { value_Image_Scale($0, tokens) }
    default: return nil
    }
}

@MainActor
func valueArgument_Image_TemplateRenderingMode(_ argument: ViewArgument?, _ tokens: RenderContext) -> Image.TemplateRenderingMode? {
    switch argument {
    case .int(let id)?: return value_Image_TemplateRenderingMode(id, tokens)
    case .view(let node)?: return node.staticValue.map { value_Image_TemplateRenderingMode($0, tokens) }
    default: return nil
    }
}

@MainActor
func valueArgument_InterpolationMethod(_ argument: ViewArgument?, _ tokens: RenderContext) -> InterpolationMethod? {
    switch argument {
    case .int(let id)?: return value_InterpolationMethod(id, tokens)
    case .view(let node)?: return node.staticValue.map { value_InterpolationMethod($0, tokens) }
    default: return nil
    }
}

@MainActor
func valueArgument_LayoutDirectionBehavior(_ argument: ViewArgument?, _ tokens: RenderContext) -> LayoutDirectionBehavior? {
    switch argument {
    case .int(let id)?: return value_LayoutDirectionBehavior(id, tokens)
    case .view(let node)?: return node.staticValue.map { value_LayoutDirectionBehavior($0, tokens) }
    default: return nil
    }
}

@MainActor
func valueArgument_LinearGradient(_ argument: ViewArgument?, _ tokens: RenderContext) -> LinearGradient? {
    switch argument {
    case .view(let node)?: return valueNode_LinearGradient(node, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_ListItemTint(_ argument: ViewArgument?, _ tokens: RenderContext) -> ListItemTint? {
    switch argument {
    case .int(let id)?: return value_ListItemTint(id, tokens)
    case .view(let node)?: return node.staticValue.map { value_ListItemTint($0, tokens) }
    default: return nil
    }
}

#if os(iOS)
@MainActor
func valueArgument_ListSectionSpacing(_ argument: ViewArgument?, _ tokens: RenderContext) -> ListSectionSpacing? {
    switch argument {
    case .int(let id)?: return value_ListSectionSpacing(id, tokens)
    case .view(let node)?: return node.staticValue.map { value_ListSectionSpacing($0, tokens) }
    default: return nil
    }
}
#endif

@MainActor
func valueArgument_MarkDimension(_ argument: ViewArgument?, _ tokens: RenderContext) -> MarkDimension? {
    switch argument {
    case .int(let id)?: return value_MarkDimension(id, tokens)
    case .view(let node)?: return valueNode_MarkDimension(node, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_MarkStackingMethod(_ argument: ViewArgument?, _ tokens: RenderContext) -> MarkStackingMethod? {
    switch argument {
    case .int(let id)?: return value_MarkStackingMethod(id, tokens)
    case .view(let node)?: return node.staticValue.map { value_MarkStackingMethod($0, tokens) }
    default: return nil
    }
}

@MainActor
func valueArgument_MaterialActiveAppearance(_ argument: ViewArgument?, _ tokens: RenderContext) -> MaterialActiveAppearance? {
    switch argument {
    case .int(let id)?: return value_MaterialActiveAppearance(id, tokens)
    case .view(let node)?: return node.staticValue.map { value_MaterialActiveAppearance($0, tokens) }
    default: return nil
    }
}

@MainActor
func valueArgument_MenuActionDismissBehavior(_ argument: ViewArgument?, _ tokens: RenderContext) -> MenuActionDismissBehavior? {
    switch argument {
    case .int(let id)?: return value_MenuActionDismissBehavior(id, tokens)
    case .view(let node)?: return node.staticValue.map { value_MenuActionDismissBehavior($0, tokens) }
    default: return nil
    }
}

@MainActor
func valueArgument_MenuOrder(_ argument: ViewArgument?, _ tokens: RenderContext) -> MenuOrder? {
    switch argument {
    case .int(let id)?: return value_MenuOrder(id, tokens)
    case .view(let node)?: return node.staticValue.map { value_MenuOrder($0, tokens) }
    default: return nil
    }
}

#if os(iOS)
@MainActor
func valueArgument_NavigationBarItem_TitleDisplayMode(_ argument: ViewArgument?, _ tokens: RenderContext) -> NavigationBarItem.TitleDisplayMode? {
    switch argument {
    case .int(let id)?: return value_NavigationBarItem_TitleDisplayMode(id, tokens)
    case .view(let node)?: return node.staticValue.map { value_NavigationBarItem_TitleDisplayMode($0, tokens) }
    default: return nil
    }
}
#endif

@MainActor
func valueArgument_PaletteSelectionEffect(_ argument: ViewArgument?, _ tokens: RenderContext) -> PaletteSelectionEffect? {
    switch argument {
    case .int(let id)?: return value_PaletteSelectionEffect(id, tokens)
    case .view(let node)?: return node.staticValue.map { value_PaletteSelectionEffect($0, tokens) }
    default: return nil
    }
}

@MainActor
func valueArgument_PinnedScrollableViews(_ argument: ViewArgument?, _ tokens: RenderContext) -> PinnedScrollableViews? {
    switch argument {
    case .int(let id)?: return value_PinnedScrollableViews(id, tokens)
    case .view(let node)? where node.api == optionSetAPI:
        return PinnedScrollableViews(node.views(0).compactMap { valueArgument_PinnedScrollableViews(.view($0), tokens) })
    case .view(let node)?: return node.staticValue.map { value_PinnedScrollableViews($0, tokens) }
    default: return nil
    }
}

#if os(macOS)
@MainActor
func valueArgument_PointerStyle(_ argument: ViewArgument?, _ tokens: RenderContext) -> PointerStyle? {
    switch argument {
    case .int(let id)?: return value_PointerStyle(id, tokens)
    case .view(let node)?: return node.staticValue.map { value_PointerStyle($0, tokens) }
    default: return nil
    }
}
#endif

#if os(iOS)
@MainActor
func valueArgument_PresentationDetent(_ argument: ViewArgument?, _ tokens: RenderContext) -> PresentationDetent? {
    switch argument {
    case .int(let id)?: return value_PresentationDetent(id, tokens)
    case .view(let node)?: return node.staticValue.map { value_PresentationDetent($0, tokens) }
    default: return nil
    }
}
#endif

@MainActor
func valueArgument_Prominence(_ argument: ViewArgument?, _ tokens: RenderContext) -> Prominence? {
    switch argument {
    case .int(let id)?: return value_Prominence(id, tokens)
    case .view(let node)?: return node.staticValue.map { value_Prominence($0, tokens) }
    default: return nil
    }
}

@MainActor
func valueArgument_RadialGradient(_ argument: ViewArgument?, _ tokens: RenderContext) -> RadialGradient? {
    switch argument {
    case .view(let node)?: return valueNode_RadialGradient(node, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_RedactionReasons(_ argument: ViewArgument?, _ tokens: RenderContext) -> RedactionReasons? {
    switch argument {
    case .int(let id)?: return value_RedactionReasons(id, tokens)
    case .view(let node)? where node.api == optionSetAPI:
        return RedactionReasons(node.views(0).compactMap { valueArgument_RedactionReasons(.view($0), tokens) })
    case .view(let node)?: return node.staticValue.map { value_RedactionReasons($0, tokens) }
    default: return nil
    }
}

@MainActor
func valueArgument_RoundedCornerStyle(_ argument: ViewArgument?, _ tokens: RenderContext) -> RoundedCornerStyle? {
    switch argument {
    case .int(let id)?: return value_RoundedCornerStyle(id, tokens)
    case .view(let node)?: return node.staticValue.map { value_RoundedCornerStyle($0, tokens) }
    default: return nil
    }
}

@MainActor
func valueArgument_SafeAreaRegions(_ argument: ViewArgument?, _ tokens: RenderContext) -> SafeAreaRegions? {
    switch argument {
    case .int(let id)?: return value_SafeAreaRegions(id, tokens)
    case .view(let node)? where node.api == optionSetAPI:
        return SafeAreaRegions(node.views(0).compactMap { valueArgument_SafeAreaRegions(.view($0), tokens) })
    case .view(let node)?: return node.staticValue.map { value_SafeAreaRegions($0, tokens) }
    default: return nil
    }
}

@MainActor
func valueArgument_ScenePadding(_ argument: ViewArgument?, _ tokens: RenderContext) -> ScenePadding? {
    switch argument {
    case .int(let id)?: return value_ScenePadding(id, tokens)
    case .view(let node)?: return node.staticValue.map { value_ScenePadding($0, tokens) }
    default: return nil
    }
}

@MainActor
func valueArgument_ScrollAnchorRole(_ argument: ViewArgument?, _ tokens: RenderContext) -> ScrollAnchorRole? {
    switch argument {
    case .int(let id)?: return value_ScrollAnchorRole(id, tokens)
    case .view(let node)?: return node.staticValue.map { value_ScrollAnchorRole($0, tokens) }
    default: return nil
    }
}

@MainActor
func valueArgument_ScrollBounceBehavior(_ argument: ViewArgument?, _ tokens: RenderContext) -> ScrollBounceBehavior? {
    switch argument {
    case .int(let id)?: return value_ScrollBounceBehavior(id, tokens)
    case .view(let node)?: return node.staticValue.map { value_ScrollBounceBehavior($0, tokens) }
    default: return nil
    }
}

@MainActor
func valueArgument_ScrollDismissesKeyboardMode(_ argument: ViewArgument?, _ tokens: RenderContext) -> ScrollDismissesKeyboardMode? {
    switch argument {
    case .int(let id)?: return value_ScrollDismissesKeyboardMode(id, tokens)
    case .view(let node)?: return node.staticValue.map { value_ScrollDismissesKeyboardMode($0, tokens) }
    default: return nil
    }
}

@MainActor
func valueArgument_ScrollEdgeEffectStyle(_ argument: ViewArgument?, _ tokens: RenderContext) -> ScrollEdgeEffectStyle? {
    switch argument {
    case .int(let id)?: return value_ScrollEdgeEffectStyle(id, tokens)
    case .view(let node)?: return node.staticValue.map { value_ScrollEdgeEffectStyle($0, tokens) }
    default: return nil
    }
}

@MainActor
func valueArgument_ScrollIndicatorVisibility(_ argument: ViewArgument?, _ tokens: RenderContext) -> ScrollIndicatorVisibility? {
    switch argument {
    case .int(let id)?: return value_ScrollIndicatorVisibility(id, tokens)
    case .view(let node)?: return node.staticValue.map { value_ScrollIndicatorVisibility($0, tokens) }
    default: return nil
    }
}

@MainActor
func valueArgument_ShapeStyleColor(_ argument: ViewArgument?, _ tokens: RenderContext) -> Color? {
    switch argument {
    case .int(let id)?: return value_ShapeStyleColor(id, tokens)
    case .view(let node)?: return valueNode_Color(node, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_Spring(_ argument: ViewArgument?, _ tokens: RenderContext) -> Spring? {
    switch argument {
    case .int(let id)?: return value_Spring(id, tokens)
    case .view(let node)?: return node.staticValue.map { value_Spring($0, tokens) }
    default: return nil
    }
}

@MainActor
func valueArgument_SpringLoadingBehavior(_ argument: ViewArgument?, _ tokens: RenderContext) -> SpringLoadingBehavior? {
    switch argument {
    case .int(let id)?: return value_SpringLoadingBehavior(id, tokens)
    case .view(let node)?: return node.staticValue.map { value_SpringLoadingBehavior($0, tokens) }
    default: return nil
    }
}

@MainActor
func valueArgument_SubmitLabel(_ argument: ViewArgument?, _ tokens: RenderContext) -> SubmitLabel? {
    switch argument {
    case .int(let id)?: return value_SubmitLabel(id, tokens)
    case .view(let node)?: return node.staticValue.map { value_SubmitLabel($0, tokens) }
    default: return nil
    }
}

@MainActor
func valueArgument_SubmitTriggers(_ argument: ViewArgument?, _ tokens: RenderContext) -> SubmitTriggers? {
    switch argument {
    case .int(let id)?: return value_SubmitTriggers(id, tokens)
    case .view(let node)? where node.api == optionSetAPI:
        return SubmitTriggers(node.views(0).compactMap { valueArgument_SubmitTriggers(.view($0), tokens) })
    case .view(let node)?: return node.staticValue.map { value_SubmitTriggers($0, tokens) }
    default: return nil
    }
}

@MainActor
func valueArgument_SymbolColorRenderingMode(_ argument: ViewArgument?, _ tokens: RenderContext) -> SymbolColorRenderingMode? {
    switch argument {
    case .int(let id)?: return value_SymbolColorRenderingMode(id, tokens)
    case .view(let node)?: return node.staticValue.map { value_SymbolColorRenderingMode($0, tokens) }
    default: return nil
    }
}

@MainActor
func valueArgument_SymbolRenderingMode(_ argument: ViewArgument?, _ tokens: RenderContext) -> SymbolRenderingMode? {
    switch argument {
    case .int(let id)?: return value_SymbolRenderingMode(id, tokens)
    case .view(let node)?: return node.staticValue.map { value_SymbolRenderingMode($0, tokens) }
    default: return nil
    }
}

@MainActor
func valueArgument_SymbolVariableValueMode(_ argument: ViewArgument?, _ tokens: RenderContext) -> SymbolVariableValueMode? {
    switch argument {
    case .int(let id)?: return value_SymbolVariableValueMode(id, tokens)
    case .view(let node)?: return node.staticValue.map { value_SymbolVariableValueMode($0, tokens) }
    default: return nil
    }
}

@MainActor
func valueArgument_SymbolVariants(_ argument: ViewArgument?, _ tokens: RenderContext) -> SymbolVariants? {
    switch argument {
    case .int(let id)?: return value_SymbolVariants(id, tokens)
    case .view(let node)?: return node.staticValue.map { value_SymbolVariants($0, tokens) }
    default: return nil
    }
}

@MainActor
func valueArgument_Text_AlignmentStrategy(_ argument: ViewArgument?, _ tokens: RenderContext) -> Text.AlignmentStrategy? {
    switch argument {
    case .int(let id)?: return value_Text_AlignmentStrategy(id, tokens)
    case .view(let node)?: return node.staticValue.map { value_Text_AlignmentStrategy($0, tokens) }
    default: return nil
    }
}

@MainActor
func valueArgument_Text_Case(_ argument: ViewArgument?, _ tokens: RenderContext) -> Text.Case? {
    switch argument {
    case .int(let id)?: return value_Text_Case(id, tokens)
    case .view(let node)?: return node.staticValue.map { value_Text_Case($0, tokens) }
    default: return nil
    }
}

@MainActor
func valueArgument_Text_LineStyle_Pattern(_ argument: ViewArgument?, _ tokens: RenderContext) -> Text.LineStyle.Pattern? {
    switch argument {
    case .int(let id)?: return value_Text_LineStyle_Pattern(id, tokens)
    case .view(let node)?: return node.staticValue.map { value_Text_LineStyle_Pattern($0, tokens) }
    default: return nil
    }
}

@MainActor
func valueArgument_Text_Scale(_ argument: ViewArgument?, _ tokens: RenderContext) -> Text.Scale? {
    switch argument {
    case .int(let id)?: return value_Text_Scale(id, tokens)
    case .view(let node)?: return node.staticValue.map { value_Text_Scale($0, tokens) }
    default: return nil
    }
}

@MainActor
func valueArgument_Text_TruncationMode(_ argument: ViewArgument?, _ tokens: RenderContext) -> Text.TruncationMode? {
    switch argument {
    case .int(let id)?: return value_Text_TruncationMode(id, tokens)
    case .view(let node)?: return node.staticValue.map { value_Text_TruncationMode($0, tokens) }
    default: return nil
    }
}

@MainActor
func valueArgument_Text_WritingDirectionStrategy(_ argument: ViewArgument?, _ tokens: RenderContext) -> Text.WritingDirectionStrategy? {
    switch argument {
    case .int(let id)?: return value_Text_WritingDirectionStrategy(id, tokens)
    case .view(let node)?: return node.staticValue.map { value_Text_WritingDirectionStrategy($0, tokens) }
    default: return nil
    }
}

@MainActor
func valueArgument_TextAlignment(_ argument: ViewArgument?, _ tokens: RenderContext) -> TextAlignment? {
    switch argument {
    case .int(let id)?: return value_TextAlignment(id, tokens)
    case .view(let node)?: return node.staticValue.map { value_TextAlignment($0, tokens) }
    default: return nil
    }
}

#if os(iOS)
@MainActor
func valueArgument_TextInputAutocapitalization(_ argument: ViewArgument?, _ tokens: RenderContext) -> TextInputAutocapitalization? {
    switch argument {
    case .int(let id)?: return value_TextInputAutocapitalization(id, tokens)
    case .view(let node)?: return node.staticValue.map { value_TextInputAutocapitalization($0, tokens) }
    default: return nil
    }
}
#endif

@available(macOS 27.0, iOS 27.0, *)
@MainActor
func valueArgument_TextInputBorderShape(_ argument: ViewArgument?, _ tokens: RenderContext) -> TextInputBorderShape? {
    switch argument {
    case .int(let id)?: return value_TextInputBorderShape(id, tokens)
    case .view(let node)?: return node.staticValue.map { value_TextInputBorderShape($0, tokens) }
    default: return nil
    }
}

#if os(iOS)
@MainActor
func valueArgument_TextInputDictationBehavior(_ argument: ViewArgument?, _ tokens: RenderContext) -> TextInputDictationBehavior? {
    switch argument {
    case .int(let id)?: return value_TextInputDictationBehavior(id, tokens)
    case .view(let node)?: return node.staticValue.map { value_TextInputDictationBehavior($0, tokens) }
    default: return nil
    }
}
#endif

@MainActor
func valueArgument_TextInputFormattingControlPlacement_Set(_ argument: ViewArgument?, _ tokens: RenderContext) -> TextInputFormattingControlPlacement.Set? {
    switch argument {
    case .int(let id)?: return value_TextInputFormattingControlPlacement_Set(id, tokens)
    case .view(let node)? where node.api == optionSetAPI:
        return TextInputFormattingControlPlacement.Set(node.views(0).compactMap { valueArgument_TextInputFormattingControlPlacement_Set(.view($0), tokens) })
    case .view(let node)?: return node.staticValue.map { value_TextInputFormattingControlPlacement_Set($0, tokens) }
    default: return nil
    }
}

@MainActor
func valueArgument_TextSelectionAffinity(_ argument: ViewArgument?, _ tokens: RenderContext) -> TextSelectionAffinity? {
    switch argument {
    case .int(let id)?: return value_TextSelectionAffinity(id, tokens)
    case .view(let node)?: return node.staticValue.map { value_TextSelectionAffinity($0, tokens) }
    default: return nil
    }
}

@MainActor
func valueArgument_TypesettingLanguage(_ argument: ViewArgument?, _ tokens: RenderContext) -> TypesettingLanguage? {
    switch argument {
    case .int(let id)?: return value_TypesettingLanguage(id, tokens)
    case .view(let node)?: return node.staticValue.map { value_TypesettingLanguage($0, tokens) }
    default: return nil
    }
}

@MainActor
func valueArgument_UnitCurve(_ argument: ViewArgument?, _ tokens: RenderContext) -> UnitCurve? {
    switch argument {
    case .int(let id)?: return value_UnitCurve(id, tokens)
    case .view(let node)?: return node.staticValue.map { value_UnitCurve($0, tokens) }
    default: return nil
    }
}

@MainActor
func valueArgument_UnitPoint(_ argument: ViewArgument?, _ tokens: RenderContext) -> UnitPoint? {
    switch argument {
    case .int(let id)?: return value_UnitPoint(id, tokens)
    case .view(let node)?: return valueNode_UnitPoint(node, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_VerticalAlignment(_ argument: ViewArgument?, _ tokens: RenderContext) -> VerticalAlignment? {
    switch argument {
    case .int(let id)?: return value_VerticalAlignment(id, tokens)
    case .view(let node)?: return node.staticValue.map { value_VerticalAlignment($0, tokens) }
    default: return nil
    }
}

@MainActor
func valueArgument_VerticalEdge(_ argument: ViewArgument?, _ tokens: RenderContext) -> VerticalEdge? {
    switch argument {
    case .int(let id)?: return value_VerticalEdge(id, tokens)
    case .view(let node)?: return node.staticValue.map { value_VerticalEdge($0, tokens) }
    default: return nil
    }
}

@MainActor
func valueArgument_VerticalEdge_Set(_ argument: ViewArgument?, _ tokens: RenderContext) -> VerticalEdge.Set? {
    switch argument {
    case .int(let id)?: return value_VerticalEdge_Set(id, tokens)
    case .view(let node)? where node.api == optionSetAPI:
        return VerticalEdge.Set(node.views(0).compactMap { valueArgument_VerticalEdge_Set(.view($0), tokens) })
    case .view(let node)?: return node.staticValue.map { value_VerticalEdge_Set($0, tokens) }
    default: return nil
    }
}

@MainActor
func valueArgument_Visibility(_ argument: ViewArgument?, _ tokens: RenderContext) -> Visibility? {
    switch argument {
    case .int(let id)?: return value_Visibility(id, tokens)
    case .view(let node)?: return node.staticValue.map { value_Visibility($0, tokens) }
    default: return nil
    }
}

@MainActor
func valueArgument_WritingToolsBehavior(_ argument: ViewArgument?, _ tokens: RenderContext) -> WritingToolsBehavior? {
    switch argument {
    case .int(let id)?: return value_WritingToolsBehavior(id, tokens)
    case .view(let node)?: return node.staticValue.map { value_WritingToolsBehavior($0, tokens) }
    default: return nil
    }
}

@MainActor
func valueNode_Angle(_ node: ViewNode, _ tokens: RenderContext) -> Angle? {
    if let id = node.staticValue { return value_Angle(id, tokens) }
    switch node.api {
    case 0: return value0(node, tokens)
    case 1: return value1(node, tokens)
    case 2: return value2(node, tokens)
    case 3: return value3(node, tokens)
    case 4: return value4(node, tokens)
    default: return nil
    }
}

@MainActor
func valueNode_AngularGradient(_ node: ViewNode, _ tokens: RenderContext) -> AngularGradient? {
    switch node.api {
    case 5: return value5(node, tokens)
    case 6: return value6(node, tokens)
    case 8: return value8(node, tokens)
    case 9: return value9(node, tokens)
    default: return nil
    }
}

@MainActor
func valueNode_Animation(_ node: ViewNode, _ tokens: RenderContext) -> Animation? {
    if let id = node.staticValue { return value_Animation(id, tokens) }
    switch node.api {
    case 17: return value17(node, tokens)
    case 18: return value18(node, tokens)
    case 19: return value19(node, tokens)
    case 20: return value20(node, tokens)
    case 21: return value21(node, tokens)
    case 22: return value22(node, tokens)
    case 23: return value23(node, tokens)
    case 24: return value24(node, tokens)
    case 25: return value25(node, tokens)
    case 26: return value26(node, tokens)
    case 27: return value27(node, tokens)
    case 28: return value28(node, tokens)
    case 29: return value29(node, tokens)
    case 30: return value30(node, tokens)
    case 31: return value31(node, tokens)
    case 32: return value32(node, tokens)
    case 33: return value33(node, tokens)
    case 34: return value34(node, tokens)
    case 35: return value35(node, tokens)
    case 36: return value36(node, tokens)
    case 37: return value37(node, tokens)
    case 38: return value38(node, tokens)
    default: return nil
    }
}

@MainActor
func valueNode_AnyTransition(_ node: ViewNode, _ tokens: RenderContext) -> AnyTransition? {
    if let id = node.staticValue { return value_AnyTransition(id, tokens) }
    switch node.api {
    case 40: return value40(node, tokens)
    case 41: return value41(node, tokens)
    case 42: return value42(node, tokens)
    case 43: return value43(node, tokens)
    case 45: return value45(node, tokens)
    case 46: return value46(node, tokens)
    case 47: return value47(node, tokens)
    default: return nil
    }
}

@MainActor
func valueNode_Color(_ node: ViewNode, _ tokens: RenderContext) -> Color? {
    if let id = node.staticValue { return value_Color(id, tokens) }
    switch node.api {
    case 135: return value135(node, tokens)
    case 136: return value136(node, tokens)
    case 137: return value137(node, tokens)
    case 139: return value139(node, tokens)
    case 140: return value140(node, tokens)
    case 141: return value141(node, tokens)
    case 143: return value143(node, tokens)
    case 146: return value146(node, tokens)
    case 147: return value147(node, tokens)
    default: return specialColor(node, tokens)
    }
}

@MainActor
func valueNode_ContentTransition(_ node: ViewNode, _ tokens: RenderContext) -> ContentTransition? {
    if let id = node.staticValue { return value_ContentTransition(id, tokens) }
    switch node.api {
    case 167: return value167(node, tokens)
    case 168: return value168(node, tokens)
    default: return nil
    }
}

@MainActor
func valueNode_EdgeInsets(_ node: ViewNode, _ tokens: RenderContext) -> EdgeInsets? {
    switch node.api {
    case 198: return value198(node, tokens)
    case 200: return value200(node, tokens)
    default: return nil
    }
}

@MainActor
func valueNode_EllipticalGradient(_ node: ViewNode, _ tokens: RenderContext) -> EllipticalGradient? {
    switch node.api {
    case 204: return value204(node, tokens)
    case 205: return value205(node, tokens)
    default: return nil
    }
}

@MainActor
func valueNode_Font(_ node: ViewNode, _ tokens: RenderContext) -> Font? {
    if let id = node.staticValue { return value_Font(id, tokens) }
    switch node.api {
    case 211: return value211(node, tokens)
    case 212: return value212(node, tokens)
    case 213: return value213(node, tokens)
    case 214: return value214(node, tokens)
    case 215: return value215(node, tokens)
    case 216: return value216(node, tokens)
    case 217: return value217(node, tokens)
    case 218: return value218(node, tokens)
    case 219: return value219(node, tokens)
    case 220: return value220(node, tokens)
    case 221: return value221(node, tokens)
    case 222: return value222(node, tokens)
    case 223: return value223(node, tokens)
    case 224: return value224(node, tokens)
    case 225: return value225(node, tokens)
    case 226: return value226(node, tokens)
    case 227: return value227(node, tokens)
    case 228: return value228(node, tokens)
    case 229: return value229(node, tokens)
    case 230: return value230(node, tokens)
    case 231: return value231(node, tokens)
    case 232: return value232(node, tokens)
    default: return nil
    }
}

@MainActor
func valueNode_Gradient(_ node: ViewNode, _ tokens: RenderContext) -> Gradient? {
    switch node.api {
    case 241: return value241(node, tokens)
    default: return nil
    }
}

@MainActor
func valueNode_GridItem(_ node: ViewNode, _ tokens: RenderContext) -> GridItem? {
    switch node.api {
    case 247: return value247(node, tokens)
    default: return nil
    }
}

@MainActor
func valueNode_GridItem_Size(_ node: ViewNode, _ tokens: RenderContext) -> GridItem.Size? {
    switch node.api {
    case 244: return value244(node, tokens)
    case 245: return value245(node, tokens)
    case 246: return value246(node, tokens)
    default: return nil
    }
}

@MainActor
func valueNode_LinearGradient(_ node: ViewNode, _ tokens: RenderContext) -> LinearGradient? {
    switch node.api {
    case 321: return value321(node, tokens)
    case 322: return value322(node, tokens)
    default: return nil
    }
}

@MainActor
func valueNode_MarkDimension(_ node: ViewNode, _ tokens: RenderContext) -> MarkDimension? {
    if let id = node.staticValue { return value_MarkDimension(id, tokens) }
    switch node.api {
    case 356: return value356(node, tokens)
    case 357: return value357(node, tokens)
    case 358: return value358(node, tokens)
    case 359: return value359(node, tokens)
    case 360: return value360(node, tokens)
    default: return nil
    }
}

@MainActor
func valueNode_RadialGradient(_ node: ViewNode, _ tokens: RenderContext) -> RadialGradient? {
    switch node.api {
    case 411: return value411(node, tokens)
    case 412: return value412(node, tokens)
    default: return nil
    }
}

@MainActor
func valueNode_UnitPoint(_ node: ViewNode, _ tokens: RenderContext) -> UnitPoint? {
    if let id = node.staticValue { return value_UnitPoint(id, tokens) }
    switch node.api {
    case 617: return value617(node, tokens)
    case 618: return value618(node, tokens)
    default: return nil
    }
}

@MainActor
func styleNode(_ node: ViewNode, _ tokens: RenderContext) -> AnyShapeStyle? {
    switch node.api {
    case 5: return value5(node, tokens).map(AnyShapeStyle.init)
    case 6: return value6(node, tokens).map(AnyShapeStyle.init)
    case 8: return value8(node, tokens).map(AnyShapeStyle.init)
    case 9: return value9(node, tokens).map(AnyShapeStyle.init)
    case 11: return AnyShapeStyle(style11(node, tokens))
    case 12: return AnyShapeStyle(style12(node, tokens))
    case 13: return AnyShapeStyle(style13(node, tokens))
    case 14: return AnyShapeStyle(style14(node, tokens))
    case 204: return value204(node, tokens).map(AnyShapeStyle.init)
    case 205: return value205(node, tokens).map(AnyShapeStyle.init)
    case 207: return AnyShapeStyle(style207(node, tokens))
    case 208: return AnyShapeStyle(style208(node, tokens))
    case 241: return value241(node, tokens).map(AnyShapeStyle.init)
    case 318: return AnyShapeStyle(style318(node, tokens))
    case 319: return AnyShapeStyle(style319(node, tokens))
    case 321: return value321(node, tokens).map(AnyShapeStyle.init)
    case 322: return value322(node, tokens).map(AnyShapeStyle.init)
    case 408: return AnyShapeStyle(style408(node, tokens))
    case 409: return AnyShapeStyle(style409(node, tokens))
    case 411: return value411(node, tokens).map(AnyShapeStyle.init)
    case 412: return value412(node, tokens).map(AnyShapeStyle.init)
    default: return specialStyle(node, tokens)
    }
}

@MainActor @inline(never)
private func style11(_ node: ViewNode, _ tokens: RenderContext) -> AngularGradient {
    AngularGradient(colors: (node.values(0, tokens, valueArgument_Color) ?? []), center: (valueArgument_UnitPoint(node.argumentValue(1), tokens) ?? value_UnitPoint(0, tokens)), angle: (valueArgument_Angle(node.argumentValue(2), tokens) ?? .zero))
}

@MainActor @inline(never)
private func style12(_ node: ViewNode, _ tokens: RenderContext) -> AngularGradient {
    AngularGradient(colors: (node.values(0, tokens, valueArgument_Color) ?? []), center: (valueArgument_UnitPoint(node.argumentValue(1), tokens) ?? value_UnitPoint(0, tokens)), startAngle: (valueArgument_Angle(node.argumentValue(2), tokens) ?? value_Angle(0, tokens)), endAngle: (valueArgument_Angle(node.argumentValue(3), tokens) ?? value_Angle(0, tokens)))
}

@MainActor @inline(never)
private func style13(_ node: ViewNode, _ tokens: RenderContext) -> AngularGradient {
    AngularGradient(gradient: (valueArgument_Gradient(node.argumentValue(0), tokens) ?? Gradient(colors: [])), center: (valueArgument_UnitPoint(node.argumentValue(1), tokens) ?? value_UnitPoint(0, tokens)), angle: (valueArgument_Angle(node.argumentValue(2), tokens) ?? .zero))
}

@MainActor @inline(never)
private func style14(_ node: ViewNode, _ tokens: RenderContext) -> AngularGradient {
    AngularGradient(gradient: (valueArgument_Gradient(node.argumentValue(0), tokens) ?? Gradient(colors: [])), center: (valueArgument_UnitPoint(node.argumentValue(1), tokens) ?? value_UnitPoint(0, tokens)), startAngle: (valueArgument_Angle(node.argumentValue(2), tokens) ?? .zero), endAngle: (valueArgument_Angle(node.argumentValue(3), tokens) ?? .zero))
}

@MainActor @inline(never)
private func style207(_ node: ViewNode, _ tokens: RenderContext) -> EllipticalGradient {
    EllipticalGradient(colors: (node.values(0, tokens, valueArgument_Color) ?? []), center: (valueArgument_UnitPoint(node.argumentValue(1), tokens) ?? .center), startRadiusFraction: (node.cgFloat(2) ?? 0), endRadiusFraction: (node.cgFloat(3) ?? 0.5))
}

@MainActor @inline(never)
private func style208(_ node: ViewNode, _ tokens: RenderContext) -> EllipticalGradient {
    EllipticalGradient(gradient: (valueArgument_Gradient(node.argumentValue(0), tokens) ?? Gradient(colors: [])), center: (valueArgument_UnitPoint(node.argumentValue(1), tokens) ?? .center), startRadiusFraction: (node.cgFloat(2) ?? 0), endRadiusFraction: (node.cgFloat(3) ?? 0.5))
}

@MainActor @inline(never)
private func style318(_ node: ViewNode, _ tokens: RenderContext) -> LinearGradient {
    LinearGradient(colors: (node.values(0, tokens, valueArgument_Color) ?? []), startPoint: (valueArgument_UnitPoint(node.argumentValue(1), tokens) ?? value_UnitPoint(0, tokens)), endPoint: (valueArgument_UnitPoint(node.argumentValue(2), tokens) ?? value_UnitPoint(0, tokens)))
}

@MainActor @inline(never)
private func style319(_ node: ViewNode, _ tokens: RenderContext) -> LinearGradient {
    LinearGradient(gradient: (valueArgument_Gradient(node.argumentValue(0), tokens) ?? Gradient(colors: [])), startPoint: (valueArgument_UnitPoint(node.argumentValue(1), tokens) ?? value_UnitPoint(0, tokens)), endPoint: (valueArgument_UnitPoint(node.argumentValue(2), tokens) ?? value_UnitPoint(0, tokens)))
}

@MainActor @inline(never)
private func style408(_ node: ViewNode, _ tokens: RenderContext) -> RadialGradient {
    RadialGradient(colors: (node.values(0, tokens, valueArgument_Color) ?? []), center: (valueArgument_UnitPoint(node.argumentValue(1), tokens) ?? value_UnitPoint(0, tokens)), startRadius: (node.cgFloat(2) ?? 0), endRadius: (node.cgFloat(3) ?? 0))
}

@MainActor @inline(never)
private func style409(_ node: ViewNode, _ tokens: RenderContext) -> RadialGradient {
    RadialGradient(gradient: (valueArgument_Gradient(node.argumentValue(0), tokens) ?? Gradient(colors: [])), center: (valueArgument_UnitPoint(node.argumentValue(1), tokens) ?? value_UnitPoint(0, tokens)), startRadius: (node.cgFloat(2) ?? 0), endRadius: (node.cgFloat(3) ?? 0))
}

@MainActor
func renderText(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    switch node.api {
    case 505: return text505(node, tokens)
    case 506: return text506(node, tokens)
    case 507: return text507(node, tokens)
    case 508: return text508(node, tokens)
    case 510: return text510(node, tokens)
    case 511: return text511(node, tokens)
    case 512: return text512(node, tokens)
    case 513: return text513(node, tokens)
    case 514: return text514(node, tokens)
    case 515: return text515(node, tokens)
    case 516: return text516(node, tokens)
    case 517: return text517(node, tokens)
    case 518: return text518(node, tokens)
    case 519: return text519(node, tokens)
    case 520: return text520(node, tokens)
    case 521: return text521(node, tokens)
    case 522: return text522(node, tokens)
    case 529: return text529(node, tokens)
    case 530: return text530(node, tokens)
    case 531: return text531(node, tokens)
    case 532: return text532(node, tokens)
    case 533: return text533(node, tokens)
    case 534: return text534(node, tokens)
    case 535: return text535(node, tokens)
    case 536: return text536(node, tokens)
    case 537: return text537(node, tokens)
    case 538: return text538(node, tokens)
    case 539: return text539(node, tokens)
    case 540: return text540(node, tokens)
    case 541: return text541(node, tokens)
    case 542: return text542(node, tokens)
    case 544: return text544(node, tokens)
    case 545: return text545(node, tokens)
    case 546: return text546(node, tokens)
    default: return Text(verbatim: "")
    }
}

@MainActor
func renderImage(_ node: ViewNode, _ tokens: RenderContext) -> Image {
    switch node.api {
    case 260: return image260(node, tokens)
    case 261: return image261(node, tokens)
    case 262: return image262(node, tokens)
    case 264: return image264(node, tokens)
    case 270: return image270(node, tokens)
    case 271: return image271(node, tokens)
    case 275: return image275(node, tokens)
    case 276: return image276(node, tokens)
    case 278: return image278(node, tokens)
    case 279: return image279(node, tokens)
    case 280: return image280(node, tokens)
    case 281: return image281(node, tokens)
    case 282: return image282(node, tokens)
    case 283: return image283(node, tokens)
    case loadedImageAPI: return imageLoadedForTheProgram(tokens)
    default: return Image(size: CGSize(width: 0, height: 0)) { _ in }
    }
}

@MainActor
func renderView(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    switch node.api {
    case 260: return AnyView(image260(node, tokens))
    case 261: return AnyView(image261(node, tokens))
    case 262: return AnyView(image262(node, tokens))
    case 264: return AnyView(image264(node, tokens))
    case 270: return AnyView(image270(node, tokens))
    case 271: return AnyView(image271(node, tokens))
    case 275: return AnyView(image275(node, tokens))
    case 276: return AnyView(image276(node, tokens))
    case 278: return AnyView(image278(node, tokens))
    case 279: return AnyView(image279(node, tokens))
    case 280: return AnyView(image280(node, tokens))
    case 281: return AnyView(image281(node, tokens))
    case 282: return AnyView(image282(node, tokens))
    case 283: return AnyView(image283(node, tokens))
    case 11: return view11(node, tokens)
    case 12: return view12(node, tokens)
    case 13: return view13(node, tokens)
    case 14: return view14(node, tokens)
    case 39: return view39(node, tokens)
    case 55: if #available(macOS 27.1, iOS 27.1, *) { return view55(node, tokens) } else { return AnyView(EmptyView()) }
    case 63: return tokens.control(view63(node, tokens), node)
    case 66: return tokens.control(view66(node, tokens), node)
    case 67: return tokens.control(view67(node, tokens), node)
    case 68: return tokens.control(view68(node, tokens), node)
    case 69: return tokens.control(view69(node, tokens), node)
    case 72: return tokens.control(view72(node, tokens), node)
    case 73: return tokens.control(view73(node, tokens), node)
    case 74: return tokens.control(view74(node, tokens), node)
    case 75: return tokens.control(view75(node, tokens), node)
    case 78: return tokens.control(view78(node, tokens), node)
    case 79: return tokens.control(view79(node, tokens), node)
    case 80: return tokens.control(view80(node, tokens), node)
    case 82: return tokens.control(view82(node, tokens), node)
    case 84: return tokens.control(view84(node, tokens), node)
    case 85: return view85(node, tokens)
    case 86: return view86(node, tokens)
    case 87: return view87(node, tokens)
    case 88: return view88(node, tokens)
    case 91: return tokens.chart(view91(node, tokens))
    case 133: return view133(node, tokens)
    case 134: return view134(node, tokens)
    case 137: return view137(node, tokens)
    case 139: return view139(node, tokens)
    case 140: return view140(node, tokens)
    case 141: return view141(node, tokens)
    case 143: return view143(node, tokens)
    case 148: return view148(node, tokens)
    case 149: return view149(node, tokens)
    case 150: return view150(node, tokens)
    case 151: return view151(node, tokens)
    case 152: return view152(node, tokens)
    case 153: return view153(node, tokens)
    case 154: return view154(node, tokens)
    case 155: return view155(node, tokens)
    case 156: return view156(node, tokens)
    case 157: return view157(node, tokens)
    case 158: return view158(node, tokens)
    case 159: return view159(node, tokens)
    case 160: return view160(node, tokens)
    case 161: return view161(node, tokens)
    case 162: return view162(node, tokens)
    case 163: return view163(node, tokens)
    case 164: return view164(node, tokens)
    case 165: return view165(node, tokens)
    case 166: return view166(node, tokens)
    case 175: return view175(node, tokens)
    case 176: return view176(node, tokens)
    case 178: return view178(node, tokens)
    case 179: return view179(node, tokens)
    case 181: return view181(node, tokens)
    case 182: return view182(node, tokens)
    case 184: return view184(node, tokens)
    case 186: return view186(node, tokens)
    case 187: return view187(node, tokens)
    case 188: return view188(node, tokens)
    case 189: return view189(node, tokens)
    case 191: return view191(node, tokens)
    case 193: return view193(node, tokens)
    case 195: return view195(node, tokens)
    case 197: return view197(node, tokens)
#if os(iOS)
    case 201: return view201(node, tokens)
#endif
    case 202: return view202(node, tokens)
    case 203: return view203(node, tokens)
    case 207: return view207(node, tokens)
    case 208: return view208(node, tokens)
    case 210: return view210(node, tokens)
    case 234: return view234(node, tokens)
    case 235: return view235(node, tokens)
    case 236: return view236(node, tokens)
    case 237: return view237(node, tokens)
    case 238: return view238(node, tokens)
    case 239: return view239(node, tokens)
    case 240: return view240(node, tokens)
    case 243: return view243(node, tokens)
    case 248: return view248(node, tokens)
    case 249: return view249(node, tokens)
    case 252: return view252(node, tokens)
    case 253: return view253(node, tokens)
    case 254: return view254(node, tokens)
    case 256: return view256(node, tokens)
    case 257: return view257(node, tokens)
    case 259: return view259(node, tokens)
    case 284: return view284(node, tokens)
    case 286: return view286(node, tokens)
    case 288: return view288(node, tokens)
    case 290: return view290(node, tokens)
    case 292: return view292(node, tokens)
    case 293: return view293(node, tokens)
    case 295: return view295(node, tokens)
    case 296: return view296(node, tokens)
    case 298: return view298(node, tokens)
    case 300: return view300(node, tokens)
    case 301: return view301(node, tokens)
    case 302: return view302(node, tokens)
    case 304: return view304(node, tokens)
    case 305: return view305(node, tokens)
    case 307: return view307(node, tokens)
    case 308: return view308(node, tokens)
    case 311: return view311(node, tokens)
    case 312: return boundedAdaptiveGrid(node, tokens, along: .vertical, view312(node, tokens))
    case 313: return view313(node, tokens)
    case 314: return boundedAdaptiveGrid(node, tokens, along: .horizontal, view314(node, tokens))
    case 315: return view315(node, tokens)
    case 318: return view318(node, tokens)
    case 319: return view319(node, tokens)
    case 353: return view353(node, tokens)
    case 361: return view361(node, tokens)
    case 365: return view365(node, tokens)
    case 367: return view367(node, tokens)
    case 371: return view371(node, tokens)
    case 373: return view373(node, tokens)
    case 376: return view376(node, tokens)
    case 378: return view378(node, tokens)
#if os(macOS)
    case 380: return view380(node, tokens)
#endif
#if os(macOS)
    case 381: return view381(node, tokens)
#endif
    case 383: return view383(node, tokens)
    case 393: return view393(node, tokens)
    case 394: return view394(node, tokens)
    case 395: return view395(node, tokens)
    case 396: return view396(node, tokens)
    case 397: return view397(node, tokens)
    case 398: return view398(node, tokens)
    case 399: return view399(node, tokens)
    case 401: return view401(node, tokens)
    case 405: return view405(node, tokens)
    case 406: return view406(node, tokens)
    case 407: return view407(node, tokens)
    case 408: return view408(node, tokens)
    case 409: return view409(node, tokens)
    case 414: return view414(node, tokens)
    case 415: return view415(node, tokens)
    case 426: return view426(node, tokens)
    case 428: return view428(node, tokens)
    case 437: return view437(node, tokens)
    case 438: return view438(node, tokens)
    case 439: return view439(node, tokens)
    case 441: return view441(node, tokens)
    case 443: return view443(node, tokens)
    case 445: return view445(node, tokens)
    case 446: return view446(node, tokens)
    case 447: return view447(node, tokens)
    case 448: return view448(node, tokens)
    case 449: return view449(node, tokens)
    case 450: return view450(node, tokens)
    case 451: return view451(node, tokens)
    case 454: return view454(node, tokens)
    case 455: return view455(node, tokens)
    case 456: return view456(node, tokens)
    case 457: return view457(node, tokens)
    case 458: return view458(node, tokens)
    case 461: return tokens.control(view461(node, tokens), node)
    case 462: return tokens.control(view462(node, tokens), node)
    case 463: return tokens.control(view463(node, tokens), node)
    case 464: return tokens.control(view464(node, tokens), node)
    case 466: return tokens.control(view466(node, tokens), node)
    case 467: return tokens.control(view467(node, tokens), node)
    case 468: return tokens.control(view468(node, tokens), node)
    case 469: return tokens.control(view469(node, tokens), node)
    case 471: return view471(node, tokens)
    case 473: return tokens.control(view473(node, tokens), node)
    case 474: return tokens.control(view474(node, tokens), node)
    case 475: return tokens.control(view475(node, tokens), node)
    case 476: return tokens.control(view476(node, tokens), node)
    case 480: return tokens.control(view480(node, tokens), node)
    case 481: return tokens.control(view481(node, tokens), node)
    case 482: return tokens.control(view482(node, tokens), node)
    case 483: return tokens.control(view483(node, tokens), node)
    case 487: return tokens.control(view487(node, tokens), node)
    case 488: return tokens.control(view488(node, tokens), node)
    case 489: return tokens.control(view489(node, tokens), node)
    case 490: return tokens.control(view490(node, tokens), node)
    case 495: return tokens.control(view495(node, tokens), node)
    case 496: return tokens.control(view496(node, tokens), node)
    case 497: return tokens.control(view497(node, tokens), node)
    case 498: return tokens.control(view498(node, tokens), node)
    case 499: return tokens.control(view499(node, tokens), node)
    case 500: return tokens.control(view500(node, tokens), node)
    case 501: return tokens.control(view501(node, tokens), node)
    case 502: return tokens.control(view502(node, tokens), node)
    case 547: return tokens.control(view547(node, tokens), node)
    case 550: return tokens.control(view550(node, tokens), node)
    case 551: return tokens.control(view551(node, tokens), node)
    case 564: return tokens.control(view564(node, tokens), node)
    case 565: return tokens.control(view565(node, tokens), node)
    case 572: return tokens.control(view572(node, tokens), node)
    case 573: return tokens.control(view573(node, tokens), node)
    case 586: return tokens.control(view586(node, tokens), node)
    case 587: return tokens.control(view587(node, tokens), node)
    case 591: if #available(macOS 27.0, iOS 27.0, *) { return view591(node, tokens) } else { return AnyView(EmptyView()) }
    case 594: return tokens.control(view594(node, tokens), node)
    case 596: return tokens.control(view596(node, tokens), node)
    case 600: return tokens.control(view600(node, tokens), node)
    case 602: return tokens.control(view602(node, tokens), node)
    case 606: return tokens.control(view606(node, tokens), node)
    case 608: return tokens.control(view608(node, tokens), node)
    case 611: return tokens.control(view611(node, tokens), node)
    case 614: return view614(node, tokens)
    case 616: return view616(node, tokens)
    case 619: return view619(node, tokens)
    case 620: return view620(node, tokens)
    case 621: return view621(node, tokens)
    case 622: return view622(node, tokens)
    case 623: return view623(node, tokens)
    case 624: return view624(node, tokens)
    case 625: return view625(node, tokens)
    case 626: return view626(node, tokens)
    case 627: return view627(node, tokens)
    case 628: return view628(node, tokens)
    case 629: return view629(node, tokens)
    case 630: return view630(node, tokens)
    case 631: return view631(node, tokens)
    case 632: return view632(node, tokens)
    case 633: return view633(node, tokens)
    case 636: return view636(node, tokens)
    case 637: return view637(node, tokens)
    case 638: return view638(node, tokens)
    case 639: return view639(node, tokens)
    case 640: return view640(node, tokens)
    case 641: return view641(node, tokens)
    case 642: return view642(node, tokens)
    case 646: return view646(node, tokens)
    case 647: return view647(node, tokens)
    case 648: return view648(node, tokens)
    case 649: return view649(node, tokens)
    case 650: return view650(node, tokens)
    case 651: return view651(node, tokens)
    case 652: return view652(node, tokens)
    case 653: return view653(node, tokens)
    case 654: return view654(node, tokens)
    case 657: return view657(node, tokens)
    case 658: return view658(node, tokens)
    case 659: return view659(node, tokens)
#if os(macOS)
    case 660: return view660(node, tokens)
#endif
    case 661: return view661(node, tokens)
    case 664: return view664(node, tokens)
    case 667: return view667(node, tokens)
    case 668: return view668(node, tokens)
    case 669: return view669(node, tokens)
    case 670: return view670(node, tokens)
    case 671: return view671(node, tokens)
    case 672: return view672(node, tokens)
    case 673: return view673(node, tokens)
    case 674: return view674(node, tokens)
    case 675: return view675(node, tokens)
    case 676: return view676(node, tokens)
    case 677: return view677(node, tokens)
    case 678: return view678(node, tokens)
    case 679: return view679(node, tokens)
    case 680: return view680(node, tokens)
    case 681: return view681(node, tokens)
    case 682: return view682(node, tokens)
    case 683: return view683(node, tokens)
    case 685: return view685(node, tokens)
    case 686: return view686(node, tokens)
    case 687: return view687(node, tokens)
    case 688: return view688(node, tokens)
    case 689: return view689(node, tokens)
    case 690: return view690(node, tokens)
    case 691: return view691(node, tokens)
    case 692: return view692(node, tokens)
    case 693: return view693(node, tokens)
    case 694: return view694(node, tokens)
    case 695: return view695(node, tokens)
    case 696: return view696(node, tokens)
    case 698: return view698(node, tokens)
    case 699: return view699(node, tokens)
    case 700: return view700(node, tokens)
    case 701: return view701(node, tokens)
    case 702: return view702(node, tokens)
    case 703: return view703(node, tokens)
    case 705: return view705(node, tokens)
    case 706: return view706(node, tokens)
    case 707: return view707(node, tokens)
    case 708: return view708(node, tokens)
    case 709: return view709(node, tokens)
    case 711: return view711(node, tokens)
    case 712: return view712(node, tokens)
    case 713: return view713(node, tokens)
    case 714: return view714(node, tokens)
    case 715: return view715(node, tokens)
    case 717: return view717(node, tokens)
    case 718: return view718(node, tokens)
    case 719: return view719(node, tokens)
    case 720: return view720(node, tokens)
    case 721: return view721(node, tokens)
    case 722: return view722(node, tokens)
    case 723: return view723(node, tokens)
    case 724: return view724(node, tokens)
    case 725: return view725(node, tokens)
    case 726: return view726(node, tokens)
    case 727: return view727(node, tokens)
    case 728: if #available(macOS 27.1, iOS 27.1, *) { return view728(node, tokens) } else { return AnyView(EmptyView()) }
    case 729: return view729(node, tokens)
    case 730: return view730(node, tokens)
#if os(iOS)
    case 732: return view732(node, tokens)
#endif
    case 733: return view733(node, tokens)
    case 736: return view736(node, tokens)
    case 737: return view737(node, tokens)
    case 738: return view738(node, tokens)
    case 739: return view739(node, tokens)
    case 741: return view741(node, tokens)
    case 742: return view742(node, tokens)
    case 743: return view743(node, tokens)
#if os(iOS)
    case 744: return view744(node, tokens)
#endif
#if os(iOS)
    case 746: return view746(node, tokens)
#endif
    case 747: return view747(node, tokens)
    case 748: return view748(node, tokens)
#if os(iOS)
    case 749: return view749(node, tokens)
#endif
    case 750: return view750(node, tokens)
#if os(macOS)
    case 751: return view751(node, tokens)
#endif
    case 752: return view752(node, tokens)
    case 753: return view753(node, tokens)
    case 754: return view754(node, tokens)
#if os(iOS)
    case 755: if #available(iOS 27.0, *) { return view755(node, tokens) } else { return AnyView(EmptyView()) }
#endif
#if os(iOS)
    case 756: if #available(iOS 27.0, *) { return view756(node, tokens) } else { return AnyView(EmptyView()) }
#endif
#if os(iOS)
    case 757: if #available(iOS 27.0, *) { return view757(node, tokens) } else { return AnyView(EmptyView()) }
#endif
#if os(iOS)
    case 759: if #available(iOS 27.0, *) { return view759(node, tokens) } else { return AnyView(EmptyView()) }
#endif
#if os(iOS)
    case 760: if #available(iOS 27.0, *) { return view760(node, tokens) } else { return AnyView(EmptyView()) }
#endif
#if os(iOS)
    case 761: if #available(iOS 27.0, *) { return view761(node, tokens) } else { return AnyView(EmptyView()) }
#endif
#if os(macOS)
    case 763: return view763(node, tokens)
#endif
    case 764: return view764(node, tokens)
#if os(macOS)
    case 765: return view765(node, tokens)
#endif
    case 767: return view767(node, tokens)
    case 768: return view768(node, tokens)
    case 769: return view769(node, tokens)
    case 770: return view770(node, tokens)
    case 771: return view771(node, tokens)
    case 772: return view772(node, tokens)
    case 774: return view774(node, tokens)
    case 775: return view775(node, tokens)
    case 776: return view776(node, tokens)
    case 777: return view777(node, tokens)
    case 778: return view778(node, tokens)
    case 780: return view780(node, tokens)
    case 781: return view781(node, tokens)
    case 782: return view782(node, tokens)
    case 784: return view784(node, tokens)
    case 785: return view785(node, tokens)
    case 786: return view786(node, tokens)
    case 787: return view787(node, tokens)
    case 788: return view788(node, tokens)
#if os(macOS)
    case 789: return view789(node, tokens)
#endif
    case 790: return view790(node, tokens)
    case 791: return view791(node, tokens)
    case 792: return view792(node, tokens)
    case 793: return view793(node, tokens)
    case 794: return view794(node, tokens)
    case 795: return view795(node, tokens)
    case 796: return view796(node, tokens)
    case 797: return view797(node, tokens)
    case 798: return view798(node, tokens)
    case 799: return view799(node, tokens)
    case 800: return view800(node, tokens)
    case 801: return view801(node, tokens)
    case 802: return view802(node, tokens)
    case 803: return view803(node, tokens)
    case 804: return view804(node, tokens)
    case 805: return view805(node, tokens)
    case 806: return view806(node, tokens)
    case 807: return view807(node, tokens)
    case 808: return view808(node, tokens)
    case 809: return view809(node, tokens)
    case 810: return view810(node, tokens)
    case 811: return view811(node, tokens)
    case 812: return view812(node, tokens)
    case 813: return view813(node, tokens)
    case 814: return view814(node, tokens)
    case 815: return view815(node, tokens)
    case 817: return view817(node, tokens)
#if os(macOS)
    case 818: return view818(node, tokens)
#endif
#if os(iOS)
    case 819: return view819(node, tokens)
#endif
#if os(iOS)
    case 820: return view820(node, tokens)
#endif
#if os(iOS)
    case 821: return view821(node, tokens)
#endif
#if os(iOS)
    case 822: return view822(node, tokens)
#endif
    case 823: return view823(node, tokens)
    case 824: return view824(node, tokens)
    case 825: if #available(macOS 27.0, iOS 27.0, *) { return view825(node, tokens) } else { return AnyView(EmptyView()) }
    case 826: return view826(node, tokens)
#if os(iOS)
    case 827: return view827(node, tokens)
#endif
    case 828: return view828(node, tokens)
    case 829: return view829(node, tokens)
    case 830: return view830(node, tokens)
#if os(iOS)
    case 831: return tokens.ownsPresentation ? view831(node, tokens) : renderView(node.view(0), tokens)
#endif
    case 832: return view832(node, tokens)
    case 833: return view833(node, tokens)
    case 834: return view834(node, tokens)
    case 835: return view835(node, tokens)
    case 836: return view836(node, tokens)
    case 837: return view837(node, tokens)
    case 838: return view838(node, tokens)
    case 839: return view839(node, tokens)
    case 840: return view840(node, tokens)
    case 841: return view841(node, tokens)
    case 842: return view842(node, tokens)
    case 843: return view843(node, tokens)
    case 844: return view844(node, tokens)
    case 845: return view845(node, tokens)
    case 847: return view847(node, tokens)
    case 848: return view848(node, tokens)
    case 849: return view849(node, tokens)
    case 850: return view850(node, tokens)
    case 851: return view851(node, tokens)
    case 852: return view852(node, tokens)
    case 853: return view853(node, tokens)
    case 854: return view854(node, tokens)
#if os(iOS)
    case 855: return view855(node, tokens)
#endif
#if os(iOS)
    case 856: return view856(node, tokens)
#endif
#if os(iOS)
    case 857: return view857(node, tokens)
#endif
    case 858: return view858(node, tokens)
    case 859: return view859(node, tokens)
#if os(iOS)
    case 860: return view860(node, tokens)
#endif
#if os(iOS)
    case 861: return view861(node, tokens)
#endif
    case 862: return view862(node, tokens)
    case 863: return view863(node, tokens)
    case 864: return view864(node, tokens)
    case 865: return view865(node, tokens)
    case 866: return view866(node, tokens)
    case 867: return view867(node, tokens)
    case 868: return view868(node, tokens)
    case 869: return view869(node, tokens)
    case 870: return view870(node, tokens)
    case 871: return view871(node, tokens)
#if os(macOS)
    case 872: return view872(node, tokens)
#endif
    case 873: return view873(node, tokens)
    case 874: return view874(node, tokens)
    case 875: return view875(node, tokens)
    case 876: return view876(node, tokens)
    case 877: return view877(node, tokens)
#if os(iOS)
    case 878: return tokens.ownsNavigationStack ? view878(node, tokens) : renderView(node.view(0), tokens)
#endif
#if os(iOS)
    case 879: return tokens.ownsNavigationStack ? view879(node, tokens) : renderView(node.view(0), tokens)
#endif
    case 880: return view880(node, tokens)
    case 882: return view882(node, tokens)
    case 883: return view883(node, tokens)
    case 884: return view884(node, tokens)
    case 885: if #available(macOS 27.0, iOS 27.0, *) { return tokens.control(view885(node, tokens), node) } else { return AnyView(EmptyView()) }
    case 886: return tokens.control(view886(node, tokens), node)
    case 887: return tokens.control(view887(node, tokens), node)
    case 888: return tokens.control(view888(node, tokens), node)
    case 892: return tokens.control(view892(node, tokens), node)
    case 893: return view893(node, tokens)
    case 894: return view894(node, tokens)
    case 895: return view895(node, tokens)
    case 896: return view896(node, tokens)
    case 897: return view897(node, tokens)
    case 898: if #available(macOS 27.1, iOS 27.1, *) { return view898(node, tokens) } else { return AnyView(EmptyView()) }
    case 899: if #available(macOS 27.1, iOS 27.1, *) { return view899(node, tokens) } else { return AnyView(EmptyView()) }
    case 900: return view900(node, tokens)
    case 901: return view901(node, tokens)
    case 902: return view902(node, tokens)
    case 903: return view903(node, tokens)
    case 904: return view904(node, tokens)
#if os(macOS)
    case 905: return view905(node, tokens)
#endif
    case 907: return view907(node, tokens)
#if os(iOS)
    case 908: return tokens.ownsPresentation ? view908(node, tokens) : renderView(node.view(0), tokens)
#endif
#if os(iOS)
    case 909: return tokens.ownsPresentation ? view909(node, tokens) : renderView(node.view(0), tokens)
#endif
#if os(iOS)
    case 911: return tokens.ownsPresentation ? view911(node, tokens) : renderView(node.view(0), tokens)
#endif
    case 912: return view912(node, tokens)
    case 913: return view913(node, tokens)
    case 914: return view914(node, tokens)
    case 915: return view915(node, tokens)
    case 916: return view916(node, tokens)
    case 917: return view917(node, tokens)
    case 918: return view918(node, tokens)
    case 919: return view919(node, tokens)
    case 920: return view920(node, tokens)
    case 921: return view921(node, tokens)
    case 922: return view922(node, tokens)
    case 923: return view923(node, tokens)
    case 924: return view924(node, tokens)
    case 926: return view926(node, tokens)
    case 927: return view927(node, tokens)
    case 928: return view928(node, tokens)
    case 929: return view929(node, tokens)
    case 930: return view930(node, tokens)
    case 931: return view931(node, tokens)
    case 932: return view932(node, tokens)
    case 933: return view933(node, tokens)
    case 934: return view934(node, tokens)
    case 935: return view935(node, tokens)
    case 936: return view936(node, tokens)
    case 937: return view937(node, tokens)
    case 938: return view938(node, tokens)
    case 939: return view939(node, tokens)
    case 941: return view941(node, tokens)
    case 942: return view942(node, tokens)
#if os(iOS)
    case 944: return view944(node, tokens)
#endif
    case 945: return view945(node, tokens)
    case 946: return view946(node, tokens)
    case 948: return view948(node, tokens)
    case 949: return view949(node, tokens)
    case 950: return view950(node, tokens)
    case 951: return view951(node, tokens)
    case 952: return view952(node, tokens)
    case 953: return view953(node, tokens)
    case 954: return view954(node, tokens)
    case 955: if #available(macOS 27.1, iOS 27.1, *) { return view955(node, tokens) } else { return AnyView(EmptyView()) }
    case 956: if #available(macOS 27.1, iOS 27.1, *) { return view956(node, tokens) } else { return AnyView(EmptyView()) }
    case 957: if #available(macOS 27.1, iOS 27.1, *) { return view957(node, tokens) } else { return AnyView(EmptyView()) }
    case 958: if #available(macOS 27.1, iOS 27.1, *) { return view958(node, tokens) } else { return AnyView(EmptyView()) }
    case 959: return view959(node, tokens)
#if os(iOS)
    case 960: return view960(node, tokens)
#endif
#if os(iOS)
    case 961: return view961(node, tokens)
#endif
    case 962: return view962(node, tokens)
    case 963: return view963(node, tokens)
    case 964: return view964(node, tokens)
    case 966: return view966(node, tokens)
    case 967: if #available(macOS 27.0, iOS 27.0, *) { return view967(node, tokens) } else { return AnyView(EmptyView()) }
    case 968: return view968(node, tokens)
    case 969: return view969(node, tokens)
    case 970: return view970(node, tokens)
    case 971: return view971(node, tokens)
    case 972: return view972(node, tokens)
    case 973: return view973(node, tokens)
#if os(iOS)
    case 974: return view974(node, tokens)
#endif
#if os(iOS)
    case 975: if #available(iOS 26.1, *) { return view975(node, tokens) } else { return AnyView(EmptyView()) }
#endif
#if os(iOS)
    case 976: return view976(node, tokens)
#endif
    case 977: return view977(node, tokens)
    case 978: return view978(node, tokens)
    case 979: return view979(node, tokens)
    case 980: return view980(node, tokens)
#if os(iOS)
    case 981: return view981(node, tokens)
#endif
    case 982: if #available(macOS 27.0, iOS 27.0, *) { return view982(node, tokens) } else { return AnyView(EmptyView()) }
#if os(macOS)
    case 983: return view983(node, tokens)
#endif
    case 984: return view984(node, tokens)
#if os(macOS)
    case 987: return view987(node, tokens)
#endif
    case 988: return view988(node, tokens)
    case 989: return view989(node, tokens)
    case 990: return view990(node, tokens)
    case 991: return view991(node, tokens)
    case 992: return view992(node, tokens)
    case 993: return view993(node, tokens)
    case 995: return view995(node, tokens)
    case 996: return view996(node, tokens)
    case 997: return view997(node, tokens)
    case 998: return view998(node, tokens)
    case 999: return view999(node, tokens)
    case 1002: return view1002(node, tokens)
    case 1003: return view1003(node, tokens)
    case 1004: return view1004(node, tokens)
    case 1005: return view1005(node, tokens)
    case 1006: return view1006(node, tokens)
    case 1007: return view1007(node, tokens)
    case 1008: return view1008(node, tokens)
    case 1009: return view1009(node, tokens)
    case 1010: return view1010(node, tokens)
    default: return specialView(node, tokens)
    }
}

@MainActor
func renderChartContent(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch node.api {
    case 48: return chart48(node, tokens)
    case 49: return chart49(node, tokens)
    case 50: return chart50(node, tokens)
    case 51: return chart51(node, tokens)
    case 52: return chart52(node, tokens)
    case 53: return chart53(node, tokens)
    case 56: return chart56(node, tokens)
    case 57: return chart57(node, tokens)
    case 58: return chart58(node, tokens)
    case 59: return chart59(node, tokens)
    case 60: return chart60(node, tokens)
    case 61: return chart61(node, tokens)
    case 62: return chart62(node, tokens)
    case 92: return chart92(node, tokens)
    case 93: return chart93(node, tokens)
    case 94: return chart94(node, tokens)
    case 95: return chart95(node, tokens)
    case 96: return chart96(node, tokens)
    case 98: return chart98(node, tokens)
    case 99: return chart99(node, tokens)
    case 100: return chart100(node, tokens)
    case 102: return chart102(node, tokens)
    case 104: return chart104(node, tokens)
    case 106: return chart106(node, tokens)
    case 107: return chart107(node, tokens)
    case 108: return chart108(node, tokens)
    case 109: return chart109(node, tokens)
    case 111: return chart111(node, tokens)
    case 112: return chart112(node, tokens)
    case 113: return chart113(node, tokens)
    case 114: return chart114(node, tokens)
    case 116: return chart116(node, tokens)
    case 117: return chart117(node, tokens)
    case 119: return chart119(node, tokens)
    case 120: return chart120(node, tokens)
    case 121: return chart121(node, tokens)
    case 122: return chart122(node, tokens)
    case 123: return chart123(node, tokens)
    case 124: return chart124(node, tokens)
    case 125: return chart125(node, tokens)
    case 127: return chart127(node, tokens)
    case 128: return chart128(node, tokens)
    case 129: return chart129(node, tokens)
    case 131: return chart131(node, tokens)
    case 132: return chart132(node, tokens)
    case 316: return chart316(node, tokens)
    case 317: return chart317(node, tokens)
    case 389: return chart389(node, tokens)
    case 390: return chart390(node, tokens)
    case 391: return chart391(node, tokens)
    case 392: return chart392(node, tokens)
    case 416: return chart416(node, tokens)
    case 417: return chart417(node, tokens)
    case 418: return chart418(node, tokens)
    case 419: return chart419(node, tokens)
    case 420: return chart420(node, tokens)
    case 421: return chart421(node, tokens)
    case 422: return chart422(node, tokens)
    case 423: return chart423(node, tokens)
    case 424: return chart424(node, tokens)
    case 425: return chart425(node, tokens)
    case 430: return chart430(node, tokens)
    case 431: return chart431(node, tokens)
    case 432: return chart432(node, tokens)
    case 433: return chart433(node, tokens)
    case 434: return chart434(node, tokens)
    case 435: return chart435(node, tokens)
    case 436: return chart436(node, tokens)
    case 453: return chart453(node, tokens)
    default: return specialChartContent(node, tokens)
    }
}

@MainActor
func shapeArgument(_ node: ViewNode, _ tokens: RenderContext) -> AnyShape {
    switch node.api {
    case 39: return AnyShape(shape39(node, tokens))
    case 85: return AnyShape(shape85(node, tokens))
    case 86: return AnyShape(shape86(node, tokens))
    case 87: return AnyShape(shape87(node, tokens))
    case 88: return AnyShape(shape88(node, tokens))
    case 133: return AnyShape(shape133(node, tokens))
    case 134: return AnyShape(shape134(node, tokens))
    case 148: return AnyShape(shape148(node, tokens))
    case 149: return AnyShape(shape149(node, tokens))
    case 150: return AnyShape(shape150(node, tokens))
    case 151: return AnyShape(shape151(node, tokens))
    case 152: return AnyShape(shape152(node, tokens))
    case 153: return AnyShape(shape153(node, tokens))
    case 154: return AnyShape(shape154(node, tokens))
    case 155: return AnyShape(shape155(node, tokens))
    case 156: return AnyShape(shape156(node, tokens))
    case 157: return AnyShape(shape157(node, tokens))
    case 158: return AnyShape(shape158(node, tokens))
    case 159: return AnyShape(shape159(node, tokens))
    case 160: return AnyShape(shape160(node, tokens))
    case 161: return AnyShape(shape161(node, tokens))
    case 162: return AnyShape(shape162(node, tokens))
    case 163: return AnyShape(shape163(node, tokens))
    case 164: return AnyShape(shape164(node, tokens))
    case 165: return AnyShape(shape165(node, tokens))
    case 166: return AnyShape(shape166(node, tokens))
    case 188: return AnyShape(shape188(node, tokens))
    case 202: return AnyShape(shape202(node, tokens))
    case 203: return AnyShape(shape203(node, tokens))
    case 383: return AnyShape(shape383(node, tokens))
    case 414: return AnyShape(shape414(node, tokens))
    case 415: return AnyShape(shape415(node, tokens))
    case 426: return AnyShape(shape426(node, tokens))
    case 428: return AnyShape(shape428(node, tokens))
    case 591: if #available(macOS 27.0, iOS 27.0, *) { return AnyShape(shape591(node, tokens)) } else { return AnyShape(Rectangle()) }
    case 614: return AnyShape(shape614(node, tokens))
    case 616: return AnyShape(shape616(node, tokens))
    case -60: return AnyShape(enginePath(node, tokens))
    case -61: return AnyShape(engineTransformedShape(node, tokens))
    case -64: return AnyShape(engineCustomShape(node, tokens))
    default: return AnyShape(Rectangle())
    }
}

@MainActor @inline(never)
private func shape39(_ node: ViewNode, _ tokens: RenderContext) -> AnyShape {
    AnyShape(shapeArgument(node.view(0), tokens))
}

@MainActor @inline(never)
private func shape85(_ node: ViewNode, _ tokens: RenderContext) -> ButtonBorderShape {
    ButtonBorderShape.buttonBorder
}

@MainActor @inline(never)
private func shape86(_ node: ViewNode, _ tokens: RenderContext) -> Capsule {
    Capsule.capsule
}

@MainActor @inline(never)
private func shape87(_ node: ViewNode, _ tokens: RenderContext) -> Capsule {
    Capsule.capsule(style: (valueArgument_RoundedCornerStyle(node.argumentValue(0), tokens) ?? value_RoundedCornerStyle(0, tokens)))
}

@MainActor @inline(never)
private func shape88(_ node: ViewNode, _ tokens: RenderContext) -> Capsule {
    Capsule(style: (valueArgument_RoundedCornerStyle(node.argumentValue(0), tokens) ?? .continuous))
}

@MainActor @inline(never)
private func shape133(_ node: ViewNode, _ tokens: RenderContext) -> Circle {
    Circle.circle
}

@MainActor @inline(never)
private func shape134(_ node: ViewNode, _ tokens: RenderContext) -> Circle {
    Circle()
}

@MainActor @inline(never)
private func shape148(_ node: ViewNode, _ tokens: RenderContext) -> ConcentricRectangle {
    ConcentricRectangle()
}

@MainActor @inline(never)
private func shape149(_ node: ViewNode, _ tokens: RenderContext) -> ConcentricRectangle {
    ConcentricRectangle(corners: (valueArgument_Edge_Corner_Style(node.argumentValue(0), tokens) ?? value_Edge_Corner_Style(0, tokens)), isUniform: (node.bool(1) ?? false))
}

@MainActor @inline(never)
private func shape150(_ node: ViewNode, _ tokens: RenderContext) -> ConcentricRectangle {
    ConcentricRectangle(topLeadingCorner: (valueArgument_Edge_Corner_Style(node.argumentValue(0), tokens) ?? .concentric), topTrailingCorner: (valueArgument_Edge_Corner_Style(node.argumentValue(1), tokens) ?? .concentric), bottomLeadingCorner: (valueArgument_Edge_Corner_Style(node.argumentValue(2), tokens) ?? .concentric), bottomTrailingCorner: (valueArgument_Edge_Corner_Style(node.argumentValue(3), tokens) ?? .concentric))
}

@MainActor @inline(never)
private func shape151(_ node: ViewNode, _ tokens: RenderContext) -> ConcentricRectangle {
    ConcentricRectangle(uniformBottomCorners: (valueArgument_Edge_Corner_Style(node.argumentValue(0), tokens) ?? .concentric), topLeadingCorner: (valueArgument_Edge_Corner_Style(node.argumentValue(1), tokens) ?? .concentric), topTrailingCorner: (valueArgument_Edge_Corner_Style(node.argumentValue(2), tokens) ?? .concentric))
}

@MainActor @inline(never)
private func shape152(_ node: ViewNode, _ tokens: RenderContext) -> ConcentricRectangle {
    ConcentricRectangle(uniformLeadingCorners: (valueArgument_Edge_Corner_Style(node.argumentValue(0), tokens) ?? .concentric), topTrailingCorner: (valueArgument_Edge_Corner_Style(node.argumentValue(1), tokens) ?? .concentric), bottomTrailingCorner: (valueArgument_Edge_Corner_Style(node.argumentValue(2), tokens) ?? .concentric))
}

@MainActor @inline(never)
private func shape153(_ node: ViewNode, _ tokens: RenderContext) -> ConcentricRectangle {
    ConcentricRectangle(uniformLeadingCorners: (valueArgument_Edge_Corner_Style(node.argumentValue(0), tokens) ?? .concentric), uniformTrailingCorners: (valueArgument_Edge_Corner_Style(node.argumentValue(1), tokens) ?? .concentric))
}

@MainActor @inline(never)
private func shape154(_ node: ViewNode, _ tokens: RenderContext) -> ConcentricRectangle {
    ConcentricRectangle(uniformTopCorners: (valueArgument_Edge_Corner_Style(node.argumentValue(0), tokens) ?? .concentric), bottomLeadingCorner: (valueArgument_Edge_Corner_Style(node.argumentValue(1), tokens) ?? .concentric), bottomTrailingCorner: (valueArgument_Edge_Corner_Style(node.argumentValue(2), tokens) ?? .concentric))
}

@MainActor @inline(never)
private func shape155(_ node: ViewNode, _ tokens: RenderContext) -> ConcentricRectangle {
    ConcentricRectangle(uniformTopCorners: (valueArgument_Edge_Corner_Style(node.argumentValue(0), tokens) ?? .concentric), uniformBottomCorners: (valueArgument_Edge_Corner_Style(node.argumentValue(1), tokens) ?? .concentric))
}

@MainActor @inline(never)
private func shape156(_ node: ViewNode, _ tokens: RenderContext) -> ConcentricRectangle {
    ConcentricRectangle(uniformTrailingCorners: (valueArgument_Edge_Corner_Style(node.argumentValue(0), tokens) ?? .concentric), topLeadingCorner: (valueArgument_Edge_Corner_Style(node.argumentValue(1), tokens) ?? .concentric), bottomLeadingCorner: (valueArgument_Edge_Corner_Style(node.argumentValue(2), tokens) ?? .concentric))
}

@MainActor @inline(never)
private func shape157(_ node: ViewNode, _ tokens: RenderContext) -> ConcentricRectangle {
    ConcentricRectangle.rect(corners: (valueArgument_Edge_Corner_Style(node.argumentValue(0), tokens) ?? value_Edge_Corner_Style(0, tokens)), isUniform: (node.bool(1) ?? false))
}

@MainActor @inline(never)
private func shape158(_ node: ViewNode, _ tokens: RenderContext) -> ConcentricRectangle {
    ConcentricRectangle.rect(topLeadingCorner: (valueArgument_Edge_Corner_Style(node.argumentValue(0), tokens) ?? value_Edge_Corner_Style(0, tokens)), topTrailingCorner: (valueArgument_Edge_Corner_Style(node.argumentValue(1), tokens) ?? value_Edge_Corner_Style(0, tokens)), bottomLeadingCorner: (valueArgument_Edge_Corner_Style(node.argumentValue(2), tokens) ?? value_Edge_Corner_Style(0, tokens)), bottomTrailingCorner: (valueArgument_Edge_Corner_Style(node.argumentValue(3), tokens) ?? value_Edge_Corner_Style(0, tokens)))
}

@MainActor @inline(never)
private func shape159(_ node: ViewNode, _ tokens: RenderContext) -> ConcentricRectangle {
    ConcentricRectangle.rect(uniformBottomCorners: (valueArgument_Edge_Corner_Style(node.argumentValue(0), tokens) ?? value_Edge_Corner_Style(0, tokens)), topLeadingCorner: (valueArgument_Edge_Corner_Style(node.argumentValue(1), tokens) ?? value_Edge_Corner_Style(0, tokens)), topTrailingCorner: (valueArgument_Edge_Corner_Style(node.argumentValue(2), tokens) ?? value_Edge_Corner_Style(0, tokens)))
}

@MainActor @inline(never)
private func shape160(_ node: ViewNode, _ tokens: RenderContext) -> ConcentricRectangle {
    ConcentricRectangle.rect(uniformLeadingCorners: (valueArgument_Edge_Corner_Style(node.argumentValue(0), tokens) ?? value_Edge_Corner_Style(0, tokens)), topTrailingCorner: (valueArgument_Edge_Corner_Style(node.argumentValue(1), tokens) ?? value_Edge_Corner_Style(0, tokens)), bottomTrailingCorner: (valueArgument_Edge_Corner_Style(node.argumentValue(2), tokens) ?? value_Edge_Corner_Style(0, tokens)))
}

@MainActor @inline(never)
private func shape161(_ node: ViewNode, _ tokens: RenderContext) -> ConcentricRectangle {
    ConcentricRectangle.rect(uniformLeadingCorners: (valueArgument_Edge_Corner_Style(node.argumentValue(0), tokens) ?? value_Edge_Corner_Style(0, tokens)), uniformTrailingCorners: (valueArgument_Edge_Corner_Style(node.argumentValue(1), tokens) ?? value_Edge_Corner_Style(0, tokens)))
}

@MainActor @inline(never)
private func shape162(_ node: ViewNode, _ tokens: RenderContext) -> ConcentricRectangle {
    ConcentricRectangle.rect(uniformTopCorners: (valueArgument_Edge_Corner_Style(node.argumentValue(0), tokens) ?? value_Edge_Corner_Style(0, tokens)), bottomLeadingCorner: (valueArgument_Edge_Corner_Style(node.argumentValue(1), tokens) ?? value_Edge_Corner_Style(0, tokens)), bottomTrailingCorner: (valueArgument_Edge_Corner_Style(node.argumentValue(2), tokens) ?? value_Edge_Corner_Style(0, tokens)))
}

@MainActor @inline(never)
private func shape163(_ node: ViewNode, _ tokens: RenderContext) -> ConcentricRectangle {
    ConcentricRectangle.rect(uniformTopCorners: (valueArgument_Edge_Corner_Style(node.argumentValue(0), tokens) ?? value_Edge_Corner_Style(0, tokens)), uniformBottomCorners: (valueArgument_Edge_Corner_Style(node.argumentValue(1), tokens) ?? value_Edge_Corner_Style(0, tokens)))
}

@MainActor @inline(never)
private func shape164(_ node: ViewNode, _ tokens: RenderContext) -> ConcentricRectangle {
    ConcentricRectangle.rect(uniformTrailingCorners: (valueArgument_Edge_Corner_Style(node.argumentValue(0), tokens) ?? value_Edge_Corner_Style(0, tokens)), topLeadingCorner: (valueArgument_Edge_Corner_Style(node.argumentValue(1), tokens) ?? value_Edge_Corner_Style(0, tokens)), bottomLeadingCorner: (valueArgument_Edge_Corner_Style(node.argumentValue(2), tokens) ?? value_Edge_Corner_Style(0, tokens)))
}

@MainActor @inline(never)
private func shape165(_ node: ViewNode, _ tokens: RenderContext) -> ContainerRelativeShape {
    ContainerRelativeShape.containerRelative
}

@MainActor @inline(never)
private func shape166(_ node: ViewNode, _ tokens: RenderContext) -> ContainerRelativeShape {
    ContainerRelativeShape()
}

@MainActor @inline(never)
private func shape188(_ node: ViewNode, _ tokens: RenderContext) -> DefaultGlassEffectShape {
    DefaultGlassEffectShape()
}

@MainActor @inline(never)
private func shape202(_ node: ViewNode, _ tokens: RenderContext) -> Ellipse {
    Ellipse.ellipse
}

@MainActor @inline(never)
private func shape203(_ node: ViewNode, _ tokens: RenderContext) -> Ellipse {
    Ellipse()
}

@MainActor @inline(never)
private func shape383(_ node: ViewNode, _ tokens: RenderContext) -> Path {
    Path()
}

@MainActor @inline(never)
private func shape414(_ node: ViewNode, _ tokens: RenderContext) -> Rectangle {
    Rectangle()
}

@MainActor @inline(never)
private func shape415(_ node: ViewNode, _ tokens: RenderContext) -> Rectangle {
    Rectangle.rect
}

@MainActor @inline(never)
private func shape426(_ node: ViewNode, _ tokens: RenderContext) -> RoundedRectangle {
    RoundedRectangle(cornerRadius: (node.cgFloat(0) ?? 0), style: (valueArgument_RoundedCornerStyle(node.argumentValue(1), tokens) ?? .continuous))
}

@MainActor @inline(never)
private func shape428(_ node: ViewNode, _ tokens: RenderContext) -> RoundedRectangle {
    RoundedRectangle.rect(cornerRadius: (node.cgFloat(0) ?? 0), style: (valueArgument_RoundedCornerStyle(node.argumentValue(1), tokens) ?? .continuous))
}

@available(macOS 27.0, iOS 27.0, *)
@MainActor @inline(never)
private func shape591(_ node: ViewNode, _ tokens: RenderContext) -> TextInputBorderShape {
    TextInputBorderShape.textInputBorder
}

@MainActor @inline(never)
private func shape614(_ node: ViewNode, _ tokens: RenderContext) -> UnevenRoundedRectangle {
    UnevenRoundedRectangle(topLeadingRadius: (node.cgFloat(0) ?? 0), bottomLeadingRadius: (node.cgFloat(1) ?? 0), bottomTrailingRadius: (node.cgFloat(2) ?? 0), topTrailingRadius: (node.cgFloat(3) ?? 0), style: (valueArgument_RoundedCornerStyle(node.argumentValue(4), tokens) ?? .continuous))
}

@MainActor @inline(never)
private func shape616(_ node: ViewNode, _ tokens: RenderContext) -> UnevenRoundedRectangle {
    UnevenRoundedRectangle.rect(topLeadingRadius: (node.cgFloat(0) ?? 0), bottomLeadingRadius: (node.cgFloat(1) ?? 0), bottomTrailingRadius: (node.cgFloat(2) ?? 0), topTrailingRadius: (node.cgFloat(3) ?? 0), style: (valueArgument_RoundedCornerStyle(node.argumentValue(4), tokens) ?? .continuous))
}

@MainActor @inline(never)
private func value0(_ node: ViewNode, _ tokens: RenderContext) -> Angle? {
    Angle.degrees((node.double(0) ?? 0))
}

@MainActor @inline(never)
private func value1(_ node: ViewNode, _ tokens: RenderContext) -> Angle? {
    Angle()
}

@MainActor @inline(never)
private func value2(_ node: ViewNode, _ tokens: RenderContext) -> Angle? {
    Angle(degrees: (node.double(0) ?? 0))
}

@MainActor @inline(never)
private func value3(_ node: ViewNode, _ tokens: RenderContext) -> Angle? {
    Angle(radians: (node.double(0) ?? 0))
}

@MainActor @inline(never)
private func value4(_ node: ViewNode, _ tokens: RenderContext) -> Angle? {
    Angle.radians((node.double(0) ?? 0))
}

@MainActor @inline(never)
private func value5(_ node: ViewNode, _ tokens: RenderContext) -> AngularGradient? {
    AngularGradient.angularGradient((valueArgument_Gradient(node.argumentValue(0), tokens) ?? Gradient(colors: [])), center: (valueArgument_UnitPoint(node.argumentValue(1), tokens) ?? value_UnitPoint(0, tokens)), startAngle: (valueArgument_Angle(node.argumentValue(2), tokens) ?? value_Angle(0, tokens)), endAngle: (valueArgument_Angle(node.argumentValue(3), tokens) ?? value_Angle(0, tokens)))
}

@MainActor @inline(never)
private func value6(_ node: ViewNode, _ tokens: RenderContext) -> AngularGradient? {
    AngularGradient.angularGradient(colors: (node.values(0, tokens, valueArgument_Color) ?? []), center: (valueArgument_UnitPoint(node.argumentValue(1), tokens) ?? value_UnitPoint(0, tokens)), startAngle: (valueArgument_Angle(node.argumentValue(2), tokens) ?? value_Angle(0, tokens)), endAngle: (valueArgument_Angle(node.argumentValue(3), tokens) ?? value_Angle(0, tokens)))
}

@MainActor @inline(never)
private func value8(_ node: ViewNode, _ tokens: RenderContext) -> AngularGradient? {
    AngularGradient.conicGradient((valueArgument_Gradient(node.argumentValue(0), tokens) ?? Gradient(colors: [])), center: (valueArgument_UnitPoint(node.argumentValue(1), tokens) ?? value_UnitPoint(0, tokens)), angle: (valueArgument_Angle(node.argumentValue(2), tokens) ?? .zero))
}

@MainActor @inline(never)
private func value9(_ node: ViewNode, _ tokens: RenderContext) -> AngularGradient? {
    AngularGradient.conicGradient(colors: (node.values(0, tokens, valueArgument_Color) ?? []), center: (valueArgument_UnitPoint(node.argumentValue(1), tokens) ?? value_UnitPoint(0, tokens)), angle: (valueArgument_Angle(node.argumentValue(2), tokens) ?? .zero))
}

@MainActor @inline(never)
private func view11(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(AngularGradient(colors: (node.values(0, tokens, valueArgument_Color) ?? []), center: (valueArgument_UnitPoint(node.argumentValue(1), tokens) ?? value_UnitPoint(0, tokens)), angle: (valueArgument_Angle(node.argumentValue(2), tokens) ?? .zero)))
}

@MainActor @inline(never)
private func view12(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(AngularGradient(colors: (node.values(0, tokens, valueArgument_Color) ?? []), center: (valueArgument_UnitPoint(node.argumentValue(1), tokens) ?? value_UnitPoint(0, tokens)), startAngle: (valueArgument_Angle(node.argumentValue(2), tokens) ?? value_Angle(0, tokens)), endAngle: (valueArgument_Angle(node.argumentValue(3), tokens) ?? value_Angle(0, tokens))))
}

@MainActor @inline(never)
private func view13(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(AngularGradient(gradient: (valueArgument_Gradient(node.argumentValue(0), tokens) ?? Gradient(colors: [])), center: (valueArgument_UnitPoint(node.argumentValue(1), tokens) ?? value_UnitPoint(0, tokens)), angle: (valueArgument_Angle(node.argumentValue(2), tokens) ?? .zero)))
}

@MainActor @inline(never)
private func view14(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(AngularGradient(gradient: (valueArgument_Gradient(node.argumentValue(0), tokens) ?? Gradient(colors: [])), center: (valueArgument_UnitPoint(node.argumentValue(1), tokens) ?? value_UnitPoint(0, tokens)), startAngle: (valueArgument_Angle(node.argumentValue(2), tokens) ?? .zero), endAngle: (valueArgument_Angle(node.argumentValue(3), tokens) ?? .zero)))
}

@MainActor @inline(never)
private func value17(_ node: ViewNode, _ tokens: RenderContext) -> Animation? {
    Animation.bouncy(duration: (node.double(0) ?? 0.5), extraBounce: (node.double(1) ?? 0.0))
}

@MainActor @inline(never)
private func value18(_ node: ViewNode, _ tokens: RenderContext) -> Animation? {
    valueArgument_Animation(node.argumentValue(0), tokens)?.delay((node.double(1) ?? 0))
}

@MainActor @inline(never)
private func value19(_ node: ViewNode, _ tokens: RenderContext) -> Animation? {
    Animation.easeIn(duration: (node.double(0) ?? 0))
}

@MainActor @inline(never)
private func value20(_ node: ViewNode, _ tokens: RenderContext) -> Animation? {
    Animation.easeInOut(duration: (node.double(0) ?? 0))
}

@MainActor @inline(never)
private func value21(_ node: ViewNode, _ tokens: RenderContext) -> Animation? {
    Animation.easeOut(duration: (node.double(0) ?? 0))
}

@MainActor @inline(never)
private func value22(_ node: ViewNode, _ tokens: RenderContext) -> Animation? {
    Animation.interactiveSpring(duration: (node.double(0) ?? 0.15), extraBounce: (node.double(1) ?? 0.0), blendDuration: (node.double(2) ?? 0.25))
}

@MainActor @inline(never)
private func value23(_ node: ViewNode, _ tokens: RenderContext) -> Animation? {
    Animation.interactiveSpring(response: (node.double(0) ?? 0.15), dampingFraction: (node.double(1) ?? 0.86), blendDuration: (node.double(2) ?? 0.25))
}

@MainActor @inline(never)
private func value24(_ node: ViewNode, _ tokens: RenderContext) -> Animation? {
    Animation.interpolatingSpring((valueArgument_Spring(node.argumentValue(0), tokens) ?? value_Spring(0, tokens)), initialVelocity: (node.double(1) ?? 0.0))
}

@MainActor @inline(never)
private func value25(_ node: ViewNode, _ tokens: RenderContext) -> Animation? {
    Animation.interpolatingSpring(duration: (node.double(0) ?? 0.5), bounce: (node.double(1) ?? 0.0), initialVelocity: (node.double(2) ?? 0.0))
}

@MainActor @inline(never)
private func value26(_ node: ViewNode, _ tokens: RenderContext) -> Animation? {
    Animation.interpolatingSpring(mass: (node.double(0) ?? 1.0), stiffness: (node.double(1) ?? 0), damping: (node.double(2) ?? 0), initialVelocity: (node.double(3) ?? 0.0))
}

@MainActor @inline(never)
private func value27(_ node: ViewNode, _ tokens: RenderContext) -> Animation? {
    Animation.linear(duration: (node.double(0) ?? 0))
}

@MainActor @inline(never)
private func value28(_ node: ViewNode, _ tokens: RenderContext) -> Animation? {
    valueArgument_Animation(node.argumentValue(0), tokens)?.logicallyComplete(after: (node.double(1) ?? 0))
}

@MainActor @inline(never)
private func value29(_ node: ViewNode, _ tokens: RenderContext) -> Animation? {
    valueArgument_Animation(node.argumentValue(0), tokens)?.repeatCount((node.int(1) ?? 0), autoreverses: (node.bool(2) ?? true))
}

@MainActor @inline(never)
private func value30(_ node: ViewNode, _ tokens: RenderContext) -> Animation? {
    valueArgument_Animation(node.argumentValue(0), tokens)?.repeatForever(autoreverses: (node.bool(1) ?? true))
}

@MainActor @inline(never)
private func value31(_ node: ViewNode, _ tokens: RenderContext) -> Animation? {
    Animation.smooth(duration: (node.double(0) ?? 0.5), extraBounce: (node.double(1) ?? 0.0))
}

@MainActor @inline(never)
private func value32(_ node: ViewNode, _ tokens: RenderContext) -> Animation? {
    Animation.snappy(duration: (node.double(0) ?? 0.5), extraBounce: (node.double(1) ?? 0.0))
}

@MainActor @inline(never)
private func value33(_ node: ViewNode, _ tokens: RenderContext) -> Animation? {
    valueArgument_Animation(node.argumentValue(0), tokens)?.speed((node.double(1) ?? 0))
}

@MainActor @inline(never)
private func value34(_ node: ViewNode, _ tokens: RenderContext) -> Animation? {
    Animation.spring((valueArgument_Spring(node.argumentValue(0), tokens) ?? value_Spring(0, tokens)), blendDuration: (node.double(1) ?? 0.0))
}

@MainActor @inline(never)
private func value35(_ node: ViewNode, _ tokens: RenderContext) -> Animation? {
    Animation.spring(duration: (node.double(0) ?? 0.5), bounce: (node.double(1) ?? 0.0), blendDuration: (node.double(2) ?? 0))
}

@MainActor @inline(never)
private func value36(_ node: ViewNode, _ tokens: RenderContext) -> Animation? {
    Animation.spring(response: (node.double(0) ?? 0.5), dampingFraction: (node.double(1) ?? 0.825), blendDuration: (node.double(2) ?? 0))
}

@MainActor @inline(never)
private func value37(_ node: ViewNode, _ tokens: RenderContext) -> Animation? {
    Animation.timingCurve((node.double(0) ?? 0), (node.double(1) ?? 0), (node.double(2) ?? 0), (node.double(3) ?? 0), duration: (node.double(4) ?? 0.35))
}

@MainActor @inline(never)
private func value38(_ node: ViewNode, _ tokens: RenderContext) -> Animation? {
    Animation.timingCurve((valueArgument_UnitCurve(node.argumentValue(0), tokens) ?? value_UnitCurve(0, tokens)), duration: (node.double(1) ?? 0))
}

@MainActor @inline(never)
private func view39(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(AnyShape(shapeArgument(node.view(0), tokens)))
}

@MainActor @inline(never)
private func value40(_ node: ViewNode, _ tokens: RenderContext) -> AnyTransition? {
    valueArgument_AnyTransition(node.argumentValue(0), tokens)?.animation(valueArgument_Animation(node.argumentValue(1), tokens))
}

@MainActor @inline(never)
private func value41(_ node: ViewNode, _ tokens: RenderContext) -> AnyTransition? {
    AnyTransition.asymmetric(insertion: (valueArgument_AnyTransition(node.argumentValue(0), tokens) ?? value_AnyTransition(0, tokens)), removal: (valueArgument_AnyTransition(node.argumentValue(1), tokens) ?? value_AnyTransition(0, tokens)))
}

@MainActor @inline(never)
private func value42(_ node: ViewNode, _ tokens: RenderContext) -> AnyTransition? {
    valueArgument_AnyTransition(node.argumentValue(0), tokens)?.combined(with: (valueArgument_AnyTransition(node.argumentValue(1), tokens) ?? value_AnyTransition(0, tokens)))
}

@MainActor @inline(never)
private func value43(_ node: ViewNode, _ tokens: RenderContext) -> AnyTransition? {
    AnyTransition.move(edge: (valueArgument_Edge(node.argumentValue(0), tokens) ?? value_Edge(0, tokens)))
}

@MainActor @inline(never)
private func value45(_ node: ViewNode, _ tokens: RenderContext) -> AnyTransition? {
    AnyTransition.offset(x: (node.cgFloat(0) ?? 0), y: (node.cgFloat(1) ?? 0))
}

@MainActor @inline(never)
private func value46(_ node: ViewNode, _ tokens: RenderContext) -> AnyTransition? {
    AnyTransition.push(from: (valueArgument_Edge(node.argumentValue(0), tokens) ?? value_Edge(0, tokens)))
}

@MainActor @inline(never)
private func value47(_ node: ViewNode, _ tokens: RenderContext) -> AnyTransition? {
    AnyTransition.scale(scale: (node.cgFloat(0) ?? 0), anchor: (valueArgument_UnitPoint(node.argumentValue(1), tokens) ?? .center))
}

@MainActor @inline(never)
private func chart48(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch (node.plottableKind(0), node.plottableKind(1), node.plottableKind(2)) {
    case (.string, .string, .string): return AnyChartContent(AreaMark(x: node.plottable(0, as: String.self), y: node.plottable(1, as: String.self), series: node.plottable(2, as: String.self), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(3), tokens) ?? .standard)))
    case (.string, .string, .int): return AnyChartContent(AreaMark(x: node.plottable(0, as: String.self), y: node.plottable(1, as: String.self), series: node.plottable(2, as: Int.self), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(3), tokens) ?? .standard)))
    case (.string, .string, .double): return AnyChartContent(AreaMark(x: node.plottable(0, as: String.self), y: node.plottable(1, as: String.self), series: node.plottable(2, as: Double.self), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(3), tokens) ?? .standard)))
    case (.string, .int, .string): return AnyChartContent(AreaMark(x: node.plottable(0, as: String.self), y: node.plottable(1, as: Int.self), series: node.plottable(2, as: String.self), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(3), tokens) ?? .standard)))
    case (.string, .int, .int): return AnyChartContent(AreaMark(x: node.plottable(0, as: String.self), y: node.plottable(1, as: Int.self), series: node.plottable(2, as: Int.self), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(3), tokens) ?? .standard)))
    case (.string, .int, .double): return AnyChartContent(AreaMark(x: node.plottable(0, as: String.self), y: node.plottable(1, as: Int.self), series: node.plottable(2, as: Double.self), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(3), tokens) ?? .standard)))
    case (.string, .double, .string): return AnyChartContent(AreaMark(x: node.plottable(0, as: String.self), y: node.plottable(1, as: Double.self), series: node.plottable(2, as: String.self), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(3), tokens) ?? .standard)))
    case (.string, .double, .int): return AnyChartContent(AreaMark(x: node.plottable(0, as: String.self), y: node.plottable(1, as: Double.self), series: node.plottable(2, as: Int.self), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(3), tokens) ?? .standard)))
    case (.string, .double, .double): return AnyChartContent(AreaMark(x: node.plottable(0, as: String.self), y: node.plottable(1, as: Double.self), series: node.plottable(2, as: Double.self), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(3), tokens) ?? .standard)))
    case (.string, .date, .string): return AnyChartContent(AreaMark(x: node.plottable(0, as: String.self), y: node.plottable(1, as: Date.self), series: node.plottable(2, as: String.self), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(3), tokens) ?? .standard)))
    case (.string, .date, .int): return AnyChartContent(AreaMark(x: node.plottable(0, as: String.self), y: node.plottable(1, as: Date.self), series: node.plottable(2, as: Int.self), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(3), tokens) ?? .standard)))
    case (.string, .date, .double): return AnyChartContent(AreaMark(x: node.plottable(0, as: String.self), y: node.plottable(1, as: Date.self), series: node.plottable(2, as: Double.self), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(3), tokens) ?? .standard)))
    case (.int, .string, .string): return AnyChartContent(AreaMark(x: node.plottable(0, as: Int.self), y: node.plottable(1, as: String.self), series: node.plottable(2, as: String.self), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(3), tokens) ?? .standard)))
    case (.int, .string, .int): return AnyChartContent(AreaMark(x: node.plottable(0, as: Int.self), y: node.plottable(1, as: String.self), series: node.plottable(2, as: Int.self), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(3), tokens) ?? .standard)))
    case (.int, .string, .double): return AnyChartContent(AreaMark(x: node.plottable(0, as: Int.self), y: node.plottable(1, as: String.self), series: node.plottable(2, as: Double.self), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(3), tokens) ?? .standard)))
    case (.int, .int, .string): return AnyChartContent(AreaMark(x: node.plottable(0, as: Int.self), y: node.plottable(1, as: Int.self), series: node.plottable(2, as: String.self), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(3), tokens) ?? .standard)))
    case (.int, .int, .int): return AnyChartContent(AreaMark(x: node.plottable(0, as: Int.self), y: node.plottable(1, as: Int.self), series: node.plottable(2, as: Int.self), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(3), tokens) ?? .standard)))
    case (.int, .int, .double): return AnyChartContent(AreaMark(x: node.plottable(0, as: Int.self), y: node.plottable(1, as: Int.self), series: node.plottable(2, as: Double.self), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(3), tokens) ?? .standard)))
    case (.int, .double, .string): return AnyChartContent(AreaMark(x: node.plottable(0, as: Int.self), y: node.plottable(1, as: Double.self), series: node.plottable(2, as: String.self), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(3), tokens) ?? .standard)))
    case (.int, .double, .int): return AnyChartContent(AreaMark(x: node.plottable(0, as: Int.self), y: node.plottable(1, as: Double.self), series: node.plottable(2, as: Int.self), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(3), tokens) ?? .standard)))
    case (.int, .double, .double): return AnyChartContent(AreaMark(x: node.plottable(0, as: Int.self), y: node.plottable(1, as: Double.self), series: node.plottable(2, as: Double.self), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(3), tokens) ?? .standard)))
    case (.int, .date, .string): return AnyChartContent(AreaMark(x: node.plottable(0, as: Int.self), y: node.plottable(1, as: Date.self), series: node.plottable(2, as: String.self), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(3), tokens) ?? .standard)))
    case (.int, .date, .int): return AnyChartContent(AreaMark(x: node.plottable(0, as: Int.self), y: node.plottable(1, as: Date.self), series: node.plottable(2, as: Int.self), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(3), tokens) ?? .standard)))
    case (.int, .date, .double): return AnyChartContent(AreaMark(x: node.plottable(0, as: Int.self), y: node.plottable(1, as: Date.self), series: node.plottable(2, as: Double.self), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(3), tokens) ?? .standard)))
    case (.double, .string, .string): return AnyChartContent(AreaMark(x: node.plottable(0, as: Double.self), y: node.plottable(1, as: String.self), series: node.plottable(2, as: String.self), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(3), tokens) ?? .standard)))
    case (.double, .string, .int): return AnyChartContent(AreaMark(x: node.plottable(0, as: Double.self), y: node.plottable(1, as: String.self), series: node.plottable(2, as: Int.self), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(3), tokens) ?? .standard)))
    case (.double, .string, .double): return AnyChartContent(AreaMark(x: node.plottable(0, as: Double.self), y: node.plottable(1, as: String.self), series: node.plottable(2, as: Double.self), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(3), tokens) ?? .standard)))
    case (.double, .int, .string): return AnyChartContent(AreaMark(x: node.plottable(0, as: Double.self), y: node.plottable(1, as: Int.self), series: node.plottable(2, as: String.self), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(3), tokens) ?? .standard)))
    case (.double, .int, .int): return AnyChartContent(AreaMark(x: node.plottable(0, as: Double.self), y: node.plottable(1, as: Int.self), series: node.plottable(2, as: Int.self), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(3), tokens) ?? .standard)))
    case (.double, .int, .double): return AnyChartContent(AreaMark(x: node.plottable(0, as: Double.self), y: node.plottable(1, as: Int.self), series: node.plottable(2, as: Double.self), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(3), tokens) ?? .standard)))
    case (.double, .double, .string): return AnyChartContent(AreaMark(x: node.plottable(0, as: Double.self), y: node.plottable(1, as: Double.self), series: node.plottable(2, as: String.self), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(3), tokens) ?? .standard)))
    case (.double, .double, .int): return AnyChartContent(AreaMark(x: node.plottable(0, as: Double.self), y: node.plottable(1, as: Double.self), series: node.plottable(2, as: Int.self), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(3), tokens) ?? .standard)))
    case (.double, .double, .double): return AnyChartContent(AreaMark(x: node.plottable(0, as: Double.self), y: node.plottable(1, as: Double.self), series: node.plottable(2, as: Double.self), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(3), tokens) ?? .standard)))
    case (.double, .date, .string): return AnyChartContent(AreaMark(x: node.plottable(0, as: Double.self), y: node.plottable(1, as: Date.self), series: node.plottable(2, as: String.self), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(3), tokens) ?? .standard)))
    case (.double, .date, .int): return AnyChartContent(AreaMark(x: node.plottable(0, as: Double.self), y: node.plottable(1, as: Date.self), series: node.plottable(2, as: Int.self), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(3), tokens) ?? .standard)))
    case (.double, .date, .double): return AnyChartContent(AreaMark(x: node.plottable(0, as: Double.self), y: node.plottable(1, as: Date.self), series: node.plottable(2, as: Double.self), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(3), tokens) ?? .standard)))
    case (.date, .string, .string): return AnyChartContent(AreaMark(x: node.plottable(0, as: Date.self), y: node.plottable(1, as: String.self), series: node.plottable(2, as: String.self), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(3), tokens) ?? .standard)))
    case (.date, .string, .int): return AnyChartContent(AreaMark(x: node.plottable(0, as: Date.self), y: node.plottable(1, as: String.self), series: node.plottable(2, as: Int.self), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(3), tokens) ?? .standard)))
    case (.date, .string, .double): return AnyChartContent(AreaMark(x: node.plottable(0, as: Date.self), y: node.plottable(1, as: String.self), series: node.plottable(2, as: Double.self), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(3), tokens) ?? .standard)))
    case (.date, .int, .string): return AnyChartContent(AreaMark(x: node.plottable(0, as: Date.self), y: node.plottable(1, as: Int.self), series: node.plottable(2, as: String.self), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(3), tokens) ?? .standard)))
    case (.date, .int, .int): return AnyChartContent(AreaMark(x: node.plottable(0, as: Date.self), y: node.plottable(1, as: Int.self), series: node.plottable(2, as: Int.self), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(3), tokens) ?? .standard)))
    case (.date, .int, .double): return AnyChartContent(AreaMark(x: node.plottable(0, as: Date.self), y: node.plottable(1, as: Int.self), series: node.plottable(2, as: Double.self), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(3), tokens) ?? .standard)))
    case (.date, .double, .string): return AnyChartContent(AreaMark(x: node.plottable(0, as: Date.self), y: node.plottable(1, as: Double.self), series: node.plottable(2, as: String.self), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(3), tokens) ?? .standard)))
    case (.date, .double, .int): return AnyChartContent(AreaMark(x: node.plottable(0, as: Date.self), y: node.plottable(1, as: Double.self), series: node.plottable(2, as: Int.self), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(3), tokens) ?? .standard)))
    case (.date, .double, .double): return AnyChartContent(AreaMark(x: node.plottable(0, as: Date.self), y: node.plottable(1, as: Double.self), series: node.plottable(2, as: Double.self), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(3), tokens) ?? .standard)))
    case (.date, .date, .string): return AnyChartContent(AreaMark(x: node.plottable(0, as: Date.self), y: node.plottable(1, as: Date.self), series: node.plottable(2, as: String.self), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(3), tokens) ?? .standard)))
    case (.date, .date, .int): return AnyChartContent(AreaMark(x: node.plottable(0, as: Date.self), y: node.plottable(1, as: Date.self), series: node.plottable(2, as: Int.self), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(3), tokens) ?? .standard)))
    default: return AnyChartContent(AreaMark(x: node.plottable(0, as: Date.self), y: node.plottable(1, as: Date.self), series: node.plottable(2, as: Double.self), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(3), tokens) ?? .standard)))
    }
}

@MainActor @inline(never)
private func chart49(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch (node.plottableKind(0), node.plottableKind(1)) {
    case (.string, .string): return AnyChartContent(AreaMark(x: node.plottable(0, as: String.self), y: node.plottable(1, as: String.self), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(2), tokens) ?? .standard)))
    case (.string, .int): return AnyChartContent(AreaMark(x: node.plottable(0, as: String.self), y: node.plottable(1, as: Int.self), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(2), tokens) ?? .standard)))
    case (.string, .double): return AnyChartContent(AreaMark(x: node.plottable(0, as: String.self), y: node.plottable(1, as: Double.self), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(2), tokens) ?? .standard)))
    case (.string, .date): return AnyChartContent(AreaMark(x: node.plottable(0, as: String.self), y: node.plottable(1, as: Date.self), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(2), tokens) ?? .standard)))
    case (.int, .string): return AnyChartContent(AreaMark(x: node.plottable(0, as: Int.self), y: node.plottable(1, as: String.self), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(2), tokens) ?? .standard)))
    case (.int, .int): return AnyChartContent(AreaMark(x: node.plottable(0, as: Int.self), y: node.plottable(1, as: Int.self), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(2), tokens) ?? .standard)))
    case (.int, .double): return AnyChartContent(AreaMark(x: node.plottable(0, as: Int.self), y: node.plottable(1, as: Double.self), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(2), tokens) ?? .standard)))
    case (.int, .date): return AnyChartContent(AreaMark(x: node.plottable(0, as: Int.self), y: node.plottable(1, as: Date.self), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(2), tokens) ?? .standard)))
    case (.double, .string): return AnyChartContent(AreaMark(x: node.plottable(0, as: Double.self), y: node.plottable(1, as: String.self), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(2), tokens) ?? .standard)))
    case (.double, .int): return AnyChartContent(AreaMark(x: node.plottable(0, as: Double.self), y: node.plottable(1, as: Int.self), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(2), tokens) ?? .standard)))
    case (.double, .double): return AnyChartContent(AreaMark(x: node.plottable(0, as: Double.self), y: node.plottable(1, as: Double.self), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(2), tokens) ?? .standard)))
    case (.double, .date): return AnyChartContent(AreaMark(x: node.plottable(0, as: Double.self), y: node.plottable(1, as: Date.self), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(2), tokens) ?? .standard)))
    case (.date, .string): return AnyChartContent(AreaMark(x: node.plottable(0, as: Date.self), y: node.plottable(1, as: String.self), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(2), tokens) ?? .standard)))
    case (.date, .int): return AnyChartContent(AreaMark(x: node.plottable(0, as: Date.self), y: node.plottable(1, as: Int.self), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(2), tokens) ?? .standard)))
    case (.date, .double): return AnyChartContent(AreaMark(x: node.plottable(0, as: Date.self), y: node.plottable(1, as: Double.self), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(2), tokens) ?? .standard)))
    default: return AnyChartContent(AreaMark(x: node.plottable(0, as: Date.self), y: node.plottable(1, as: Date.self), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(2), tokens) ?? .standard)))
    }
}

@MainActor @inline(never)
private func chart50(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch (node.plottableKind(0), node.plottableKind(1)) {
    case (.string, .string): return AnyChartContent(AreaMark(x: node.plottable(0, as: String.self), yStart: node.plottable(1, as: String.self), yEnd: node.plottable(2, as: String.self)))
    case (.string, .int): return AnyChartContent(AreaMark(x: node.plottable(0, as: String.self), yStart: node.plottable(1, as: Int.self), yEnd: node.plottable(2, as: Int.self)))
    case (.string, .double): return AnyChartContent(AreaMark(x: node.plottable(0, as: String.self), yStart: node.plottable(1, as: Double.self), yEnd: node.plottable(2, as: Double.self)))
    case (.string, .date): return AnyChartContent(AreaMark(x: node.plottable(0, as: String.self), yStart: node.plottable(1, as: Date.self), yEnd: node.plottable(2, as: Date.self)))
    case (.int, .string): return AnyChartContent(AreaMark(x: node.plottable(0, as: Int.self), yStart: node.plottable(1, as: String.self), yEnd: node.plottable(2, as: String.self)))
    case (.int, .int): return AnyChartContent(AreaMark(x: node.plottable(0, as: Int.self), yStart: node.plottable(1, as: Int.self), yEnd: node.plottable(2, as: Int.self)))
    case (.int, .double): return AnyChartContent(AreaMark(x: node.plottable(0, as: Int.self), yStart: node.plottable(1, as: Double.self), yEnd: node.plottable(2, as: Double.self)))
    case (.int, .date): return AnyChartContent(AreaMark(x: node.plottable(0, as: Int.self), yStart: node.plottable(1, as: Date.self), yEnd: node.plottable(2, as: Date.self)))
    case (.double, .string): return AnyChartContent(AreaMark(x: node.plottable(0, as: Double.self), yStart: node.plottable(1, as: String.self), yEnd: node.plottable(2, as: String.self)))
    case (.double, .int): return AnyChartContent(AreaMark(x: node.plottable(0, as: Double.self), yStart: node.plottable(1, as: Int.self), yEnd: node.plottable(2, as: Int.self)))
    case (.double, .double): return AnyChartContent(AreaMark(x: node.plottable(0, as: Double.self), yStart: node.plottable(1, as: Double.self), yEnd: node.plottable(2, as: Double.self)))
    case (.double, .date): return AnyChartContent(AreaMark(x: node.plottable(0, as: Double.self), yStart: node.plottable(1, as: Date.self), yEnd: node.plottable(2, as: Date.self)))
    case (.date, .string): return AnyChartContent(AreaMark(x: node.plottable(0, as: Date.self), yStart: node.plottable(1, as: String.self), yEnd: node.plottable(2, as: String.self)))
    case (.date, .int): return AnyChartContent(AreaMark(x: node.plottable(0, as: Date.self), yStart: node.plottable(1, as: Int.self), yEnd: node.plottable(2, as: Int.self)))
    case (.date, .double): return AnyChartContent(AreaMark(x: node.plottable(0, as: Date.self), yStart: node.plottable(1, as: Double.self), yEnd: node.plottable(2, as: Double.self)))
    default: return AnyChartContent(AreaMark(x: node.plottable(0, as: Date.self), yStart: node.plottable(1, as: Date.self), yEnd: node.plottable(2, as: Date.self)))
    }
}

@MainActor @inline(never)
private func chart51(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch (node.plottableKind(0), node.plottableKind(1), node.plottableKind(3)) {
    case (.string, .string, .string): return AnyChartContent(AreaMark(x: node.plottable(0, as: String.self), yStart: node.plottable(1, as: String.self), yEnd: node.plottable(2, as: String.self), series: node.plottable(3, as: String.self)))
    case (.string, .string, .int): return AnyChartContent(AreaMark(x: node.plottable(0, as: String.self), yStart: node.plottable(1, as: String.self), yEnd: node.plottable(2, as: String.self), series: node.plottable(3, as: Int.self)))
    case (.string, .string, .double): return AnyChartContent(AreaMark(x: node.plottable(0, as: String.self), yStart: node.plottable(1, as: String.self), yEnd: node.plottable(2, as: String.self), series: node.plottable(3, as: Double.self)))
    case (.string, .int, .string): return AnyChartContent(AreaMark(x: node.plottable(0, as: String.self), yStart: node.plottable(1, as: Int.self), yEnd: node.plottable(2, as: Int.self), series: node.plottable(3, as: String.self)))
    case (.string, .int, .int): return AnyChartContent(AreaMark(x: node.plottable(0, as: String.self), yStart: node.plottable(1, as: Int.self), yEnd: node.plottable(2, as: Int.self), series: node.plottable(3, as: Int.self)))
    case (.string, .int, .double): return AnyChartContent(AreaMark(x: node.plottable(0, as: String.self), yStart: node.plottable(1, as: Int.self), yEnd: node.plottable(2, as: Int.self), series: node.plottable(3, as: Double.self)))
    case (.string, .double, .string): return AnyChartContent(AreaMark(x: node.plottable(0, as: String.self), yStart: node.plottable(1, as: Double.self), yEnd: node.plottable(2, as: Double.self), series: node.plottable(3, as: String.self)))
    case (.string, .double, .int): return AnyChartContent(AreaMark(x: node.plottable(0, as: String.self), yStart: node.plottable(1, as: Double.self), yEnd: node.plottable(2, as: Double.self), series: node.plottable(3, as: Int.self)))
    case (.string, .double, .double): return AnyChartContent(AreaMark(x: node.plottable(0, as: String.self), yStart: node.plottable(1, as: Double.self), yEnd: node.plottable(2, as: Double.self), series: node.plottable(3, as: Double.self)))
    case (.string, .date, .string): return AnyChartContent(AreaMark(x: node.plottable(0, as: String.self), yStart: node.plottable(1, as: Date.self), yEnd: node.plottable(2, as: Date.self), series: node.plottable(3, as: String.self)))
    case (.string, .date, .int): return AnyChartContent(AreaMark(x: node.plottable(0, as: String.self), yStart: node.plottable(1, as: Date.self), yEnd: node.plottable(2, as: Date.self), series: node.plottable(3, as: Int.self)))
    case (.string, .date, .double): return AnyChartContent(AreaMark(x: node.plottable(0, as: String.self), yStart: node.plottable(1, as: Date.self), yEnd: node.plottable(2, as: Date.self), series: node.plottable(3, as: Double.self)))
    case (.int, .string, .string): return AnyChartContent(AreaMark(x: node.plottable(0, as: Int.self), yStart: node.plottable(1, as: String.self), yEnd: node.plottable(2, as: String.self), series: node.plottable(3, as: String.self)))
    case (.int, .string, .int): return AnyChartContent(AreaMark(x: node.plottable(0, as: Int.self), yStart: node.plottable(1, as: String.self), yEnd: node.plottable(2, as: String.self), series: node.plottable(3, as: Int.self)))
    case (.int, .string, .double): return AnyChartContent(AreaMark(x: node.plottable(0, as: Int.self), yStart: node.plottable(1, as: String.self), yEnd: node.plottable(2, as: String.self), series: node.plottable(3, as: Double.self)))
    case (.int, .int, .string): return AnyChartContent(AreaMark(x: node.plottable(0, as: Int.self), yStart: node.plottable(1, as: Int.self), yEnd: node.plottable(2, as: Int.self), series: node.plottable(3, as: String.self)))
    case (.int, .int, .int): return AnyChartContent(AreaMark(x: node.plottable(0, as: Int.self), yStart: node.plottable(1, as: Int.self), yEnd: node.plottable(2, as: Int.self), series: node.plottable(3, as: Int.self)))
    case (.int, .int, .double): return AnyChartContent(AreaMark(x: node.plottable(0, as: Int.self), yStart: node.plottable(1, as: Int.self), yEnd: node.plottable(2, as: Int.self), series: node.plottable(3, as: Double.self)))
    case (.int, .double, .string): return AnyChartContent(AreaMark(x: node.plottable(0, as: Int.self), yStart: node.plottable(1, as: Double.self), yEnd: node.plottable(2, as: Double.self), series: node.plottable(3, as: String.self)))
    case (.int, .double, .int): return AnyChartContent(AreaMark(x: node.plottable(0, as: Int.self), yStart: node.plottable(1, as: Double.self), yEnd: node.plottable(2, as: Double.self), series: node.plottable(3, as: Int.self)))
    case (.int, .double, .double): return AnyChartContent(AreaMark(x: node.plottable(0, as: Int.self), yStart: node.plottable(1, as: Double.self), yEnd: node.plottable(2, as: Double.self), series: node.plottable(3, as: Double.self)))
    case (.int, .date, .string): return AnyChartContent(AreaMark(x: node.plottable(0, as: Int.self), yStart: node.plottable(1, as: Date.self), yEnd: node.plottable(2, as: Date.self), series: node.plottable(3, as: String.self)))
    case (.int, .date, .int): return AnyChartContent(AreaMark(x: node.plottable(0, as: Int.self), yStart: node.plottable(1, as: Date.self), yEnd: node.plottable(2, as: Date.self), series: node.plottable(3, as: Int.self)))
    case (.int, .date, .double): return AnyChartContent(AreaMark(x: node.plottable(0, as: Int.self), yStart: node.plottable(1, as: Date.self), yEnd: node.plottable(2, as: Date.self), series: node.plottable(3, as: Double.self)))
    case (.double, .string, .string): return AnyChartContent(AreaMark(x: node.plottable(0, as: Double.self), yStart: node.plottable(1, as: String.self), yEnd: node.plottable(2, as: String.self), series: node.plottable(3, as: String.self)))
    case (.double, .string, .int): return AnyChartContent(AreaMark(x: node.plottable(0, as: Double.self), yStart: node.plottable(1, as: String.self), yEnd: node.plottable(2, as: String.self), series: node.plottable(3, as: Int.self)))
    case (.double, .string, .double): return AnyChartContent(AreaMark(x: node.plottable(0, as: Double.self), yStart: node.plottable(1, as: String.self), yEnd: node.plottable(2, as: String.self), series: node.plottable(3, as: Double.self)))
    case (.double, .int, .string): return AnyChartContent(AreaMark(x: node.plottable(0, as: Double.self), yStart: node.plottable(1, as: Int.self), yEnd: node.plottable(2, as: Int.self), series: node.plottable(3, as: String.self)))
    case (.double, .int, .int): return AnyChartContent(AreaMark(x: node.plottable(0, as: Double.self), yStart: node.plottable(1, as: Int.self), yEnd: node.plottable(2, as: Int.self), series: node.plottable(3, as: Int.self)))
    case (.double, .int, .double): return AnyChartContent(AreaMark(x: node.plottable(0, as: Double.self), yStart: node.plottable(1, as: Int.self), yEnd: node.plottable(2, as: Int.self), series: node.plottable(3, as: Double.self)))
    case (.double, .double, .string): return AnyChartContent(AreaMark(x: node.plottable(0, as: Double.self), yStart: node.plottable(1, as: Double.self), yEnd: node.plottable(2, as: Double.self), series: node.plottable(3, as: String.self)))
    case (.double, .double, .int): return AnyChartContent(AreaMark(x: node.plottable(0, as: Double.self), yStart: node.plottable(1, as: Double.self), yEnd: node.plottable(2, as: Double.self), series: node.plottable(3, as: Int.self)))
    case (.double, .double, .double): return AnyChartContent(AreaMark(x: node.plottable(0, as: Double.self), yStart: node.plottable(1, as: Double.self), yEnd: node.plottable(2, as: Double.self), series: node.plottable(3, as: Double.self)))
    case (.double, .date, .string): return AnyChartContent(AreaMark(x: node.plottable(0, as: Double.self), yStart: node.plottable(1, as: Date.self), yEnd: node.plottable(2, as: Date.self), series: node.plottable(3, as: String.self)))
    case (.double, .date, .int): return AnyChartContent(AreaMark(x: node.plottable(0, as: Double.self), yStart: node.plottable(1, as: Date.self), yEnd: node.plottable(2, as: Date.self), series: node.plottable(3, as: Int.self)))
    case (.double, .date, .double): return AnyChartContent(AreaMark(x: node.plottable(0, as: Double.self), yStart: node.plottable(1, as: Date.self), yEnd: node.plottable(2, as: Date.self), series: node.plottable(3, as: Double.self)))
    case (.date, .string, .string): return AnyChartContent(AreaMark(x: node.plottable(0, as: Date.self), yStart: node.plottable(1, as: String.self), yEnd: node.plottable(2, as: String.self), series: node.plottable(3, as: String.self)))
    case (.date, .string, .int): return AnyChartContent(AreaMark(x: node.plottable(0, as: Date.self), yStart: node.plottable(1, as: String.self), yEnd: node.plottable(2, as: String.self), series: node.plottable(3, as: Int.self)))
    case (.date, .string, .double): return AnyChartContent(AreaMark(x: node.plottable(0, as: Date.self), yStart: node.plottable(1, as: String.self), yEnd: node.plottable(2, as: String.self), series: node.plottable(3, as: Double.self)))
    case (.date, .int, .string): return AnyChartContent(AreaMark(x: node.plottable(0, as: Date.self), yStart: node.plottable(1, as: Int.self), yEnd: node.plottable(2, as: Int.self), series: node.plottable(3, as: String.self)))
    case (.date, .int, .int): return AnyChartContent(AreaMark(x: node.plottable(0, as: Date.self), yStart: node.plottable(1, as: Int.self), yEnd: node.plottable(2, as: Int.self), series: node.plottable(3, as: Int.self)))
    case (.date, .int, .double): return AnyChartContent(AreaMark(x: node.plottable(0, as: Date.self), yStart: node.plottable(1, as: Int.self), yEnd: node.plottable(2, as: Int.self), series: node.plottable(3, as: Double.self)))
    case (.date, .double, .string): return AnyChartContent(AreaMark(x: node.plottable(0, as: Date.self), yStart: node.plottable(1, as: Double.self), yEnd: node.plottable(2, as: Double.self), series: node.plottable(3, as: String.self)))
    case (.date, .double, .int): return AnyChartContent(AreaMark(x: node.plottable(0, as: Date.self), yStart: node.plottable(1, as: Double.self), yEnd: node.plottable(2, as: Double.self), series: node.plottable(3, as: Int.self)))
    case (.date, .double, .double): return AnyChartContent(AreaMark(x: node.plottable(0, as: Date.self), yStart: node.plottable(1, as: Double.self), yEnd: node.plottable(2, as: Double.self), series: node.plottable(3, as: Double.self)))
    case (.date, .date, .string): return AnyChartContent(AreaMark(x: node.plottable(0, as: Date.self), yStart: node.plottable(1, as: Date.self), yEnd: node.plottable(2, as: Date.self), series: node.plottable(3, as: String.self)))
    case (.date, .date, .int): return AnyChartContent(AreaMark(x: node.plottable(0, as: Date.self), yStart: node.plottable(1, as: Date.self), yEnd: node.plottable(2, as: Date.self), series: node.plottable(3, as: Int.self)))
    default: return AnyChartContent(AreaMark(x: node.plottable(0, as: Date.self), yStart: node.plottable(1, as: Date.self), yEnd: node.plottable(2, as: Date.self), series: node.plottable(3, as: Double.self)))
    }
}

@MainActor @inline(never)
private func chart52(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch (node.plottableKind(0), node.plottableKind(2)) {
    case (.string, .string): return AnyChartContent(AreaMark(xStart: node.plottable(0, as: String.self), xEnd: node.plottable(1, as: String.self), y: node.plottable(2, as: String.self)))
    case (.string, .int): return AnyChartContent(AreaMark(xStart: node.plottable(0, as: String.self), xEnd: node.plottable(1, as: String.self), y: node.plottable(2, as: Int.self)))
    case (.string, .double): return AnyChartContent(AreaMark(xStart: node.plottable(0, as: String.self), xEnd: node.plottable(1, as: String.self), y: node.plottable(2, as: Double.self)))
    case (.string, .date): return AnyChartContent(AreaMark(xStart: node.plottable(0, as: String.self), xEnd: node.plottable(1, as: String.self), y: node.plottable(2, as: Date.self)))
    case (.int, .string): return AnyChartContent(AreaMark(xStart: node.plottable(0, as: Int.self), xEnd: node.plottable(1, as: Int.self), y: node.plottable(2, as: String.self)))
    case (.int, .int): return AnyChartContent(AreaMark(xStart: node.plottable(0, as: Int.self), xEnd: node.plottable(1, as: Int.self), y: node.plottable(2, as: Int.self)))
    case (.int, .double): return AnyChartContent(AreaMark(xStart: node.plottable(0, as: Int.self), xEnd: node.plottable(1, as: Int.self), y: node.plottable(2, as: Double.self)))
    case (.int, .date): return AnyChartContent(AreaMark(xStart: node.plottable(0, as: Int.self), xEnd: node.plottable(1, as: Int.self), y: node.plottable(2, as: Date.self)))
    case (.double, .string): return AnyChartContent(AreaMark(xStart: node.plottable(0, as: Double.self), xEnd: node.plottable(1, as: Double.self), y: node.plottable(2, as: String.self)))
    case (.double, .int): return AnyChartContent(AreaMark(xStart: node.plottable(0, as: Double.self), xEnd: node.plottable(1, as: Double.self), y: node.plottable(2, as: Int.self)))
    case (.double, .double): return AnyChartContent(AreaMark(xStart: node.plottable(0, as: Double.self), xEnd: node.plottable(1, as: Double.self), y: node.plottable(2, as: Double.self)))
    case (.double, .date): return AnyChartContent(AreaMark(xStart: node.plottable(0, as: Double.self), xEnd: node.plottable(1, as: Double.self), y: node.plottable(2, as: Date.self)))
    case (.date, .string): return AnyChartContent(AreaMark(xStart: node.plottable(0, as: Date.self), xEnd: node.plottable(1, as: Date.self), y: node.plottable(2, as: String.self)))
    case (.date, .int): return AnyChartContent(AreaMark(xStart: node.plottable(0, as: Date.self), xEnd: node.plottable(1, as: Date.self), y: node.plottable(2, as: Int.self)))
    case (.date, .double): return AnyChartContent(AreaMark(xStart: node.plottable(0, as: Date.self), xEnd: node.plottable(1, as: Date.self), y: node.plottable(2, as: Double.self)))
    default: return AnyChartContent(AreaMark(xStart: node.plottable(0, as: Date.self), xEnd: node.plottable(1, as: Date.self), y: node.plottable(2, as: Date.self)))
    }
}

@MainActor @inline(never)
private func chart53(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch (node.plottableKind(0), node.plottableKind(2), node.plottableKind(3)) {
    case (.string, .string, .string): return AnyChartContent(AreaMark(xStart: node.plottable(0, as: String.self), xEnd: node.plottable(1, as: String.self), y: node.plottable(2, as: String.self), series: node.plottable(3, as: String.self)))
    case (.string, .string, .int): return AnyChartContent(AreaMark(xStart: node.plottable(0, as: String.self), xEnd: node.plottable(1, as: String.self), y: node.plottable(2, as: String.self), series: node.plottable(3, as: Int.self)))
    case (.string, .string, .double): return AnyChartContent(AreaMark(xStart: node.plottable(0, as: String.self), xEnd: node.plottable(1, as: String.self), y: node.plottable(2, as: String.self), series: node.plottable(3, as: Double.self)))
    case (.string, .int, .string): return AnyChartContent(AreaMark(xStart: node.plottable(0, as: String.self), xEnd: node.plottable(1, as: String.self), y: node.plottable(2, as: Int.self), series: node.plottable(3, as: String.self)))
    case (.string, .int, .int): return AnyChartContent(AreaMark(xStart: node.plottable(0, as: String.self), xEnd: node.plottable(1, as: String.self), y: node.plottable(2, as: Int.self), series: node.plottable(3, as: Int.self)))
    case (.string, .int, .double): return AnyChartContent(AreaMark(xStart: node.plottable(0, as: String.self), xEnd: node.plottable(1, as: String.self), y: node.plottable(2, as: Int.self), series: node.plottable(3, as: Double.self)))
    case (.string, .double, .string): return AnyChartContent(AreaMark(xStart: node.plottable(0, as: String.self), xEnd: node.plottable(1, as: String.self), y: node.plottable(2, as: Double.self), series: node.plottable(3, as: String.self)))
    case (.string, .double, .int): return AnyChartContent(AreaMark(xStart: node.plottable(0, as: String.self), xEnd: node.plottable(1, as: String.self), y: node.plottable(2, as: Double.self), series: node.plottable(3, as: Int.self)))
    case (.string, .double, .double): return AnyChartContent(AreaMark(xStart: node.plottable(0, as: String.self), xEnd: node.plottable(1, as: String.self), y: node.plottable(2, as: Double.self), series: node.plottable(3, as: Double.self)))
    case (.string, .date, .string): return AnyChartContent(AreaMark(xStart: node.plottable(0, as: String.self), xEnd: node.plottable(1, as: String.self), y: node.plottable(2, as: Date.self), series: node.plottable(3, as: String.self)))
    case (.string, .date, .int): return AnyChartContent(AreaMark(xStart: node.plottable(0, as: String.self), xEnd: node.plottable(1, as: String.self), y: node.plottable(2, as: Date.self), series: node.plottable(3, as: Int.self)))
    case (.string, .date, .double): return AnyChartContent(AreaMark(xStart: node.plottable(0, as: String.self), xEnd: node.plottable(1, as: String.self), y: node.plottable(2, as: Date.self), series: node.plottable(3, as: Double.self)))
    case (.int, .string, .string): return AnyChartContent(AreaMark(xStart: node.plottable(0, as: Int.self), xEnd: node.plottable(1, as: Int.self), y: node.plottable(2, as: String.self), series: node.plottable(3, as: String.self)))
    case (.int, .string, .int): return AnyChartContent(AreaMark(xStart: node.plottable(0, as: Int.self), xEnd: node.plottable(1, as: Int.self), y: node.plottable(2, as: String.self), series: node.plottable(3, as: Int.self)))
    case (.int, .string, .double): return AnyChartContent(AreaMark(xStart: node.plottable(0, as: Int.self), xEnd: node.plottable(1, as: Int.self), y: node.plottable(2, as: String.self), series: node.plottable(3, as: Double.self)))
    case (.int, .int, .string): return AnyChartContent(AreaMark(xStart: node.plottable(0, as: Int.self), xEnd: node.plottable(1, as: Int.self), y: node.plottable(2, as: Int.self), series: node.plottable(3, as: String.self)))
    case (.int, .int, .int): return AnyChartContent(AreaMark(xStart: node.plottable(0, as: Int.self), xEnd: node.plottable(1, as: Int.self), y: node.plottable(2, as: Int.self), series: node.plottable(3, as: Int.self)))
    case (.int, .int, .double): return AnyChartContent(AreaMark(xStart: node.plottable(0, as: Int.self), xEnd: node.plottable(1, as: Int.self), y: node.plottable(2, as: Int.self), series: node.plottable(3, as: Double.self)))
    case (.int, .double, .string): return AnyChartContent(AreaMark(xStart: node.plottable(0, as: Int.self), xEnd: node.plottable(1, as: Int.self), y: node.plottable(2, as: Double.self), series: node.plottable(3, as: String.self)))
    case (.int, .double, .int): return AnyChartContent(AreaMark(xStart: node.plottable(0, as: Int.self), xEnd: node.plottable(1, as: Int.self), y: node.plottable(2, as: Double.self), series: node.plottable(3, as: Int.self)))
    case (.int, .double, .double): return AnyChartContent(AreaMark(xStart: node.plottable(0, as: Int.self), xEnd: node.plottable(1, as: Int.self), y: node.plottable(2, as: Double.self), series: node.plottable(3, as: Double.self)))
    case (.int, .date, .string): return AnyChartContent(AreaMark(xStart: node.plottable(0, as: Int.self), xEnd: node.plottable(1, as: Int.self), y: node.plottable(2, as: Date.self), series: node.plottable(3, as: String.self)))
    case (.int, .date, .int): return AnyChartContent(AreaMark(xStart: node.plottable(0, as: Int.self), xEnd: node.plottable(1, as: Int.self), y: node.plottable(2, as: Date.self), series: node.plottable(3, as: Int.self)))
    case (.int, .date, .double): return AnyChartContent(AreaMark(xStart: node.plottable(0, as: Int.self), xEnd: node.plottable(1, as: Int.self), y: node.plottable(2, as: Date.self), series: node.plottable(3, as: Double.self)))
    case (.double, .string, .string): return AnyChartContent(AreaMark(xStart: node.plottable(0, as: Double.self), xEnd: node.plottable(1, as: Double.self), y: node.plottable(2, as: String.self), series: node.plottable(3, as: String.self)))
    case (.double, .string, .int): return AnyChartContent(AreaMark(xStart: node.plottable(0, as: Double.self), xEnd: node.plottable(1, as: Double.self), y: node.plottable(2, as: String.self), series: node.plottable(3, as: Int.self)))
    case (.double, .string, .double): return AnyChartContent(AreaMark(xStart: node.plottable(0, as: Double.self), xEnd: node.plottable(1, as: Double.self), y: node.plottable(2, as: String.self), series: node.plottable(3, as: Double.self)))
    case (.double, .int, .string): return AnyChartContent(AreaMark(xStart: node.plottable(0, as: Double.self), xEnd: node.plottable(1, as: Double.self), y: node.plottable(2, as: Int.self), series: node.plottable(3, as: String.self)))
    case (.double, .int, .int): return AnyChartContent(AreaMark(xStart: node.plottable(0, as: Double.self), xEnd: node.plottable(1, as: Double.self), y: node.plottable(2, as: Int.self), series: node.plottable(3, as: Int.self)))
    case (.double, .int, .double): return AnyChartContent(AreaMark(xStart: node.plottable(0, as: Double.self), xEnd: node.plottable(1, as: Double.self), y: node.plottable(2, as: Int.self), series: node.plottable(3, as: Double.self)))
    case (.double, .double, .string): return AnyChartContent(AreaMark(xStart: node.plottable(0, as: Double.self), xEnd: node.plottable(1, as: Double.self), y: node.plottable(2, as: Double.self), series: node.plottable(3, as: String.self)))
    case (.double, .double, .int): return AnyChartContent(AreaMark(xStart: node.plottable(0, as: Double.self), xEnd: node.plottable(1, as: Double.self), y: node.plottable(2, as: Double.self), series: node.plottable(3, as: Int.self)))
    case (.double, .double, .double): return AnyChartContent(AreaMark(xStart: node.plottable(0, as: Double.self), xEnd: node.plottable(1, as: Double.self), y: node.plottable(2, as: Double.self), series: node.plottable(3, as: Double.self)))
    case (.double, .date, .string): return AnyChartContent(AreaMark(xStart: node.plottable(0, as: Double.self), xEnd: node.plottable(1, as: Double.self), y: node.plottable(2, as: Date.self), series: node.plottable(3, as: String.self)))
    case (.double, .date, .int): return AnyChartContent(AreaMark(xStart: node.plottable(0, as: Double.self), xEnd: node.plottable(1, as: Double.self), y: node.plottable(2, as: Date.self), series: node.plottable(3, as: Int.self)))
    case (.double, .date, .double): return AnyChartContent(AreaMark(xStart: node.plottable(0, as: Double.self), xEnd: node.plottable(1, as: Double.self), y: node.plottable(2, as: Date.self), series: node.plottable(3, as: Double.self)))
    case (.date, .string, .string): return AnyChartContent(AreaMark(xStart: node.plottable(0, as: Date.self), xEnd: node.plottable(1, as: Date.self), y: node.plottable(2, as: String.self), series: node.plottable(3, as: String.self)))
    case (.date, .string, .int): return AnyChartContent(AreaMark(xStart: node.plottable(0, as: Date.self), xEnd: node.plottable(1, as: Date.self), y: node.plottable(2, as: String.self), series: node.plottable(3, as: Int.self)))
    case (.date, .string, .double): return AnyChartContent(AreaMark(xStart: node.plottable(0, as: Date.self), xEnd: node.plottable(1, as: Date.self), y: node.plottable(2, as: String.self), series: node.plottable(3, as: Double.self)))
    case (.date, .int, .string): return AnyChartContent(AreaMark(xStart: node.plottable(0, as: Date.self), xEnd: node.plottable(1, as: Date.self), y: node.plottable(2, as: Int.self), series: node.plottable(3, as: String.self)))
    case (.date, .int, .int): return AnyChartContent(AreaMark(xStart: node.plottable(0, as: Date.self), xEnd: node.plottable(1, as: Date.self), y: node.plottable(2, as: Int.self), series: node.plottable(3, as: Int.self)))
    case (.date, .int, .double): return AnyChartContent(AreaMark(xStart: node.plottable(0, as: Date.self), xEnd: node.plottable(1, as: Date.self), y: node.plottable(2, as: Int.self), series: node.plottable(3, as: Double.self)))
    case (.date, .double, .string): return AnyChartContent(AreaMark(xStart: node.plottable(0, as: Date.self), xEnd: node.plottable(1, as: Date.self), y: node.plottable(2, as: Double.self), series: node.plottable(3, as: String.self)))
    case (.date, .double, .int): return AnyChartContent(AreaMark(xStart: node.plottable(0, as: Date.self), xEnd: node.plottable(1, as: Date.self), y: node.plottable(2, as: Double.self), series: node.plottable(3, as: Int.self)))
    case (.date, .double, .double): return AnyChartContent(AreaMark(xStart: node.plottable(0, as: Date.self), xEnd: node.plottable(1, as: Date.self), y: node.plottable(2, as: Double.self), series: node.plottable(3, as: Double.self)))
    case (.date, .date, .string): return AnyChartContent(AreaMark(xStart: node.plottable(0, as: Date.self), xEnd: node.plottable(1, as: Date.self), y: node.plottable(2, as: Date.self), series: node.plottable(3, as: String.self)))
    case (.date, .date, .int): return AnyChartContent(AreaMark(xStart: node.plottable(0, as: Date.self), xEnd: node.plottable(1, as: Date.self), y: node.plottable(2, as: Date.self), series: node.plottable(3, as: Int.self)))
    default: return AnyChartContent(AreaMark(xStart: node.plottable(0, as: Date.self), xEnd: node.plottable(1, as: Date.self), y: node.plottable(2, as: Date.self), series: node.plottable(3, as: Double.self)))
    }
}

@available(macOS 27.1, iOS 27.1, *)
@MainActor @inline(never)
private func view55(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(ArrangementView(primary: { ChildViews(nodes: node.views(0), tokens: tokens) }, secondary: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func chart56(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch (node.plottableKind(0), node.plottableKind(1)) {
    case (.string, .string): return AnyChartContent(BarMark(x: node.plottable(0, as: String.self), y: node.plottable(1, as: String.self), width: (valueArgument_MarkDimension(node.argumentValue(2), tokens) ?? .automatic), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(4), tokens) ?? .standard)))
    case (.string, .int): return AnyChartContent(BarMark(x: node.plottable(0, as: String.self), y: node.plottable(1, as: Int.self), width: (valueArgument_MarkDimension(node.argumentValue(2), tokens) ?? .automatic), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(4), tokens) ?? .standard)))
    case (.string, .double): return AnyChartContent(BarMark(x: node.plottable(0, as: String.self), y: node.plottable(1, as: Double.self), width: (valueArgument_MarkDimension(node.argumentValue(2), tokens) ?? .automatic), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(4), tokens) ?? .standard)))
    case (.string, .date): return AnyChartContent(BarMark(x: node.plottable(0, as: String.self), y: node.plottable(1, as: Date.self), width: (valueArgument_MarkDimension(node.argumentValue(2), tokens) ?? .automatic), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(4), tokens) ?? .standard)))
    case (.int, .string): return AnyChartContent(BarMark(x: node.plottable(0, as: Int.self), y: node.plottable(1, as: String.self), width: (valueArgument_MarkDimension(node.argumentValue(2), tokens) ?? .automatic), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(4), tokens) ?? .standard)))
    case (.int, .int): return AnyChartContent(BarMark(x: node.plottable(0, as: Int.self), y: node.plottable(1, as: Int.self), width: (valueArgument_MarkDimension(node.argumentValue(2), tokens) ?? .automatic), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(4), tokens) ?? .standard)))
    case (.int, .double): return AnyChartContent(BarMark(x: node.plottable(0, as: Int.self), y: node.plottable(1, as: Double.self), width: (valueArgument_MarkDimension(node.argumentValue(2), tokens) ?? .automatic), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(4), tokens) ?? .standard)))
    case (.int, .date): return AnyChartContent(BarMark(x: node.plottable(0, as: Int.self), y: node.plottable(1, as: Date.self), width: (valueArgument_MarkDimension(node.argumentValue(2), tokens) ?? .automatic), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(4), tokens) ?? .standard)))
    case (.double, .string): return AnyChartContent(BarMark(x: node.plottable(0, as: Double.self), y: node.plottable(1, as: String.self), width: (valueArgument_MarkDimension(node.argumentValue(2), tokens) ?? .automatic), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(4), tokens) ?? .standard)))
    case (.double, .int): return AnyChartContent(BarMark(x: node.plottable(0, as: Double.self), y: node.plottable(1, as: Int.self), width: (valueArgument_MarkDimension(node.argumentValue(2), tokens) ?? .automatic), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(4), tokens) ?? .standard)))
    case (.double, .double): return AnyChartContent(BarMark(x: node.plottable(0, as: Double.self), y: node.plottable(1, as: Double.self), width: (valueArgument_MarkDimension(node.argumentValue(2), tokens) ?? .automatic), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(4), tokens) ?? .standard)))
    case (.double, .date): return AnyChartContent(BarMark(x: node.plottable(0, as: Double.self), y: node.plottable(1, as: Date.self), width: (valueArgument_MarkDimension(node.argumentValue(2), tokens) ?? .automatic), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(4), tokens) ?? .standard)))
    case (.date, .string): return AnyChartContent(BarMark(x: node.plottable(0, as: Date.self), y: node.plottable(1, as: String.self), width: (valueArgument_MarkDimension(node.argumentValue(2), tokens) ?? .automatic), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(4), tokens) ?? .standard)))
    case (.date, .int): return AnyChartContent(BarMark(x: node.plottable(0, as: Date.self), y: node.plottable(1, as: Int.self), width: (valueArgument_MarkDimension(node.argumentValue(2), tokens) ?? .automatic), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(4), tokens) ?? .standard)))
    case (.date, .double): return AnyChartContent(BarMark(x: node.plottable(0, as: Date.self), y: node.plottable(1, as: Double.self), width: (valueArgument_MarkDimension(node.argumentValue(2), tokens) ?? .automatic), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(4), tokens) ?? .standard)))
    default: return AnyChartContent(BarMark(x: node.plottable(0, as: Date.self), y: node.plottable(1, as: Date.self), width: (valueArgument_MarkDimension(node.argumentValue(2), tokens) ?? .automatic), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(4), tokens) ?? .standard)))
    }
}

@MainActor @inline(never)
private func chart57(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch (node.plottableKind(0)) {
    case (.string): return AnyChartContent(BarMark(x: node.plottable(0, as: String.self), yStart: node.cgFloat(1), yEnd: node.cgFloat(2), width: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(4), tokens) ?? .standard)))
    case (.int): return AnyChartContent(BarMark(x: node.plottable(0, as: Int.self), yStart: node.cgFloat(1), yEnd: node.cgFloat(2), width: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(4), tokens) ?? .standard)))
    case (.double): return AnyChartContent(BarMark(x: node.plottable(0, as: Double.self), yStart: node.cgFloat(1), yEnd: node.cgFloat(2), width: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(4), tokens) ?? .standard)))
    default: return AnyChartContent(BarMark(x: node.plottable(0, as: Date.self), yStart: node.cgFloat(1), yEnd: node.cgFloat(2), width: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(4), tokens) ?? .standard)))
    }
}

@MainActor @inline(never)
private func chart58(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch (node.plottableKind(0), node.plottableKind(1)) {
    case (.string, .string): return AnyChartContent(BarMark(x: node.plottable(0, as: String.self), yStart: node.plottable(1, as: String.self), yEnd: node.plottable(2, as: String.self), width: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    case (.string, .int): return AnyChartContent(BarMark(x: node.plottable(0, as: String.self), yStart: node.plottable(1, as: Int.self), yEnd: node.plottable(2, as: Int.self), width: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    case (.string, .double): return AnyChartContent(BarMark(x: node.plottable(0, as: String.self), yStart: node.plottable(1, as: Double.self), yEnd: node.plottable(2, as: Double.self), width: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    case (.string, .date): return AnyChartContent(BarMark(x: node.plottable(0, as: String.self), yStart: node.plottable(1, as: Date.self), yEnd: node.plottable(2, as: Date.self), width: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    case (.int, .string): return AnyChartContent(BarMark(x: node.plottable(0, as: Int.self), yStart: node.plottable(1, as: String.self), yEnd: node.plottable(2, as: String.self), width: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    case (.int, .int): return AnyChartContent(BarMark(x: node.plottable(0, as: Int.self), yStart: node.plottable(1, as: Int.self), yEnd: node.plottable(2, as: Int.self), width: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    case (.int, .double): return AnyChartContent(BarMark(x: node.plottable(0, as: Int.self), yStart: node.plottable(1, as: Double.self), yEnd: node.plottable(2, as: Double.self), width: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    case (.int, .date): return AnyChartContent(BarMark(x: node.plottable(0, as: Int.self), yStart: node.plottable(1, as: Date.self), yEnd: node.plottable(2, as: Date.self), width: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    case (.double, .string): return AnyChartContent(BarMark(x: node.plottable(0, as: Double.self), yStart: node.plottable(1, as: String.self), yEnd: node.plottable(2, as: String.self), width: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    case (.double, .int): return AnyChartContent(BarMark(x: node.plottable(0, as: Double.self), yStart: node.plottable(1, as: Int.self), yEnd: node.plottable(2, as: Int.self), width: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    case (.double, .double): return AnyChartContent(BarMark(x: node.plottable(0, as: Double.self), yStart: node.plottable(1, as: Double.self), yEnd: node.plottable(2, as: Double.self), width: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    case (.double, .date): return AnyChartContent(BarMark(x: node.plottable(0, as: Double.self), yStart: node.plottable(1, as: Date.self), yEnd: node.plottable(2, as: Date.self), width: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    case (.date, .string): return AnyChartContent(BarMark(x: node.plottable(0, as: Date.self), yStart: node.plottable(1, as: String.self), yEnd: node.plottable(2, as: String.self), width: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    case (.date, .int): return AnyChartContent(BarMark(x: node.plottable(0, as: Date.self), yStart: node.plottable(1, as: Int.self), yEnd: node.plottable(2, as: Int.self), width: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    case (.date, .double): return AnyChartContent(BarMark(x: node.plottable(0, as: Date.self), yStart: node.plottable(1, as: Double.self), yEnd: node.plottable(2, as: Double.self), width: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    default: return AnyChartContent(BarMark(x: node.plottable(0, as: Date.self), yStart: node.plottable(1, as: Date.self), yEnd: node.plottable(2, as: Date.self), width: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    }
}

@MainActor @inline(never)
private func chart59(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch (node.plottableKind(2)) {
    case (.string): return AnyChartContent(BarMark(xStart: node.cgFloat(0), xEnd: node.cgFloat(1), y: node.plottable(2, as: String.self), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(4), tokens) ?? .standard)))
    case (.int): return AnyChartContent(BarMark(xStart: node.cgFloat(0), xEnd: node.cgFloat(1), y: node.plottable(2, as: Int.self), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(4), tokens) ?? .standard)))
    case (.double): return AnyChartContent(BarMark(xStart: node.cgFloat(0), xEnd: node.cgFloat(1), y: node.plottable(2, as: Double.self), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(4), tokens) ?? .standard)))
    default: return AnyChartContent(BarMark(xStart: node.cgFloat(0), xEnd: node.cgFloat(1), y: node.plottable(2, as: Date.self), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(4), tokens) ?? .standard)))
    }
}

@MainActor @inline(never)
private func chart60(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch (node.plottableKind(2)) {
    case (.string): return AnyChartContent(BarMark(xStart: node.cgFloat(0), xEnd: node.cgFloat(1), yStart: node.plottable(2, as: String.self), yEnd: node.plottable(3, as: String.self)))
    case (.int): return AnyChartContent(BarMark(xStart: node.cgFloat(0), xEnd: node.cgFloat(1), yStart: node.plottable(2, as: Int.self), yEnd: node.plottable(3, as: Int.self)))
    case (.double): return AnyChartContent(BarMark(xStart: node.cgFloat(0), xEnd: node.cgFloat(1), yStart: node.plottable(2, as: Double.self), yEnd: node.plottable(3, as: Double.self)))
    default: return AnyChartContent(BarMark(xStart: node.cgFloat(0), xEnd: node.cgFloat(1), yStart: node.plottable(2, as: Date.self), yEnd: node.plottable(3, as: Date.self)))
    }
}

@MainActor @inline(never)
private func chart61(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch (node.plottableKind(0), node.plottableKind(2)) {
    case (.string, .string): return AnyChartContent(BarMark(xStart: node.plottable(0, as: String.self), xEnd: node.plottable(1, as: String.self), y: node.plottable(2, as: String.self), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    case (.string, .int): return AnyChartContent(BarMark(xStart: node.plottable(0, as: String.self), xEnd: node.plottable(1, as: String.self), y: node.plottable(2, as: Int.self), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    case (.string, .double): return AnyChartContent(BarMark(xStart: node.plottable(0, as: String.self), xEnd: node.plottable(1, as: String.self), y: node.plottable(2, as: Double.self), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    case (.string, .date): return AnyChartContent(BarMark(xStart: node.plottable(0, as: String.self), xEnd: node.plottable(1, as: String.self), y: node.plottable(2, as: Date.self), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    case (.int, .string): return AnyChartContent(BarMark(xStart: node.plottable(0, as: Int.self), xEnd: node.plottable(1, as: Int.self), y: node.plottable(2, as: String.self), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    case (.int, .int): return AnyChartContent(BarMark(xStart: node.plottable(0, as: Int.self), xEnd: node.plottable(1, as: Int.self), y: node.plottable(2, as: Int.self), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    case (.int, .double): return AnyChartContent(BarMark(xStart: node.plottable(0, as: Int.self), xEnd: node.plottable(1, as: Int.self), y: node.plottable(2, as: Double.self), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    case (.int, .date): return AnyChartContent(BarMark(xStart: node.plottable(0, as: Int.self), xEnd: node.plottable(1, as: Int.self), y: node.plottable(2, as: Date.self), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    case (.double, .string): return AnyChartContent(BarMark(xStart: node.plottable(0, as: Double.self), xEnd: node.plottable(1, as: Double.self), y: node.plottable(2, as: String.self), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    case (.double, .int): return AnyChartContent(BarMark(xStart: node.plottable(0, as: Double.self), xEnd: node.plottable(1, as: Double.self), y: node.plottable(2, as: Int.self), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    case (.double, .double): return AnyChartContent(BarMark(xStart: node.plottable(0, as: Double.self), xEnd: node.plottable(1, as: Double.self), y: node.plottable(2, as: Double.self), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    case (.double, .date): return AnyChartContent(BarMark(xStart: node.plottable(0, as: Double.self), xEnd: node.plottable(1, as: Double.self), y: node.plottable(2, as: Date.self), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    case (.date, .string): return AnyChartContent(BarMark(xStart: node.plottable(0, as: Date.self), xEnd: node.plottable(1, as: Date.self), y: node.plottable(2, as: String.self), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    case (.date, .int): return AnyChartContent(BarMark(xStart: node.plottable(0, as: Date.self), xEnd: node.plottable(1, as: Date.self), y: node.plottable(2, as: Int.self), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    case (.date, .double): return AnyChartContent(BarMark(xStart: node.plottable(0, as: Date.self), xEnd: node.plottable(1, as: Date.self), y: node.plottable(2, as: Double.self), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    default: return AnyChartContent(BarMark(xStart: node.plottable(0, as: Date.self), xEnd: node.plottable(1, as: Date.self), y: node.plottable(2, as: Date.self), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    }
}

@MainActor @inline(never)
private func chart62(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch (node.plottableKind(0)) {
    case (.string): return AnyChartContent(BarMark(xStart: node.plottable(0, as: String.self), xEnd: node.plottable(1, as: String.self), yStart: node.cgFloat(2), yEnd: node.cgFloat(3)))
    case (.int): return AnyChartContent(BarMark(xStart: node.plottable(0, as: Int.self), xEnd: node.plottable(1, as: Int.self), yStart: node.cgFloat(2), yEnd: node.cgFloat(3)))
    case (.double): return AnyChartContent(BarMark(xStart: node.plottable(0, as: Double.self), xEnd: node.plottable(1, as: Double.self), yStart: node.cgFloat(2), yEnd: node.cgFloat(3)))
    default: return AnyChartContent(BarMark(xStart: node.plottable(0, as: Date.self), xEnd: node.plottable(1, as: Date.self), yStart: node.cgFloat(2), yEnd: node.cgFloat(3)))
    }
}

@MainActor @inline(never)
private func view63(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Button(action: { tokens.perform(node.action(1)) }, label: { isolatedText(node.key(0, tokens) ?? LocalizedStringKey("")) }))
}

@MainActor @inline(never)
private func view66(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Button(role: valueArgument_ButtonRole(node.argumentValue(1), tokens), action: { tokens.perform(node.action(2)) }, label: { isolatedText(node.key(0, tokens) ?? LocalizedStringKey("")) }))
}

@MainActor @inline(never)
private func view67(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Button(action: { tokens.perform(node.action(2)) }, label: { Label(title: { isolatedText(node.key(0, tokens) ?? LocalizedStringKey("")) }, icon: { Image(systemName: (node.string(1) ?? "")) }) }))
}

@MainActor @inline(never)
private func view68(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Button(role: valueArgument_ButtonRole(node.argumentValue(2), tokens), action: { tokens.perform(node.action(3)) }, label: { Label(title: { isolatedText(node.key(0, tokens) ?? LocalizedStringKey("")) }, icon: { Image(systemName: (node.string(1) ?? "")) }) }))
}

@MainActor @inline(never)
private func view69(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Button((node.resource(0) ?? LocalizedStringResource(stringLiteral: "")), action: { tokens.perform(node.action(1)) }))
}

@MainActor @inline(never)
private func view72(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Button((node.resource(0) ?? LocalizedStringResource(stringLiteral: "")), role: valueArgument_ButtonRole(node.argumentValue(1), tokens), action: { tokens.perform(node.action(2)) }))
}

@MainActor @inline(never)
private func view73(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Button((node.resource(0) ?? LocalizedStringResource(stringLiteral: "")), systemImage: (node.string(1) ?? ""), action: { tokens.perform(node.action(2)) }))
}

@MainActor @inline(never)
private func view74(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Button((node.resource(0) ?? LocalizedStringResource(stringLiteral: "")), systemImage: (node.string(1) ?? ""), role: valueArgument_ButtonRole(node.argumentValue(2), tokens), action: { tokens.perform(node.action(3)) }))
}

@MainActor @inline(never)
private func view75(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Button((node.string(0) ?? ""), action: { tokens.perform(node.action(1)) }))
}

@MainActor @inline(never)
private func view78(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Button((node.string(0) ?? ""), role: valueArgument_ButtonRole(node.argumentValue(1), tokens), action: { tokens.perform(node.action(2)) }))
}

@MainActor @inline(never)
private func view79(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Button((node.string(0) ?? ""), systemImage: (node.string(1) ?? ""), action: { tokens.perform(node.action(2)) }))
}

@MainActor @inline(never)
private func view80(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Button((node.string(0) ?? ""), systemImage: (node.string(1) ?? ""), role: valueArgument_ButtonRole(node.argumentValue(2), tokens), action: { tokens.perform(node.action(3)) }))
}

@MainActor @inline(never)
private func view82(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Button(action: { tokens.perform(node.action(0)) }, label: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view84(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Button(role: valueArgument_ButtonRole(node.argumentValue(0), tokens), action: { tokens.perform(node.action(1)) }, label: { ChildViews(nodes: node.views(2), tokens: tokens) }))
}

@MainActor @inline(never)
private func view85(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(ButtonBorderShape.buttonBorder)
}

@MainActor @inline(never)
private func view86(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Capsule.capsule)
}

@MainActor @inline(never)
private func view87(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Capsule.capsule(style: (valueArgument_RoundedCornerStyle(node.argumentValue(0), tokens) ?? value_RoundedCornerStyle(0, tokens))))
}

@MainActor @inline(never)
private func view88(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Capsule(style: (valueArgument_RoundedCornerStyle(node.argumentValue(0), tokens) ?? .continuous)))
}

@MainActor @inline(never)
private func view91(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Chart(content: { ChartChildren(nodes: node.views(0), tokens: tokens) }))
}

@MainActor @inline(never)
private func chart92(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    AnyChartContent(renderChartContent(node.view(0), tokens).accessibilityHidden((node.bool(1) ?? false)))
}

@MainActor @inline(never)
private func chart93(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    AnyChartContent(renderChartContent(node.view(0), tokens).accessibilityIdentifier((node.string(1) ?? "")))
}

@MainActor @inline(never)
private func chart94(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    AnyChartContent(renderChartContent(node.view(0), tokens).accessibilityLabel(isolatedText(node.key(1, tokens) ?? LocalizedStringKey(""))))
}

@MainActor @inline(never)
private func chart95(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    AnyChartContent(renderChartContent(node.view(0), tokens).accessibilityLabel((node.resource(1) ?? LocalizedStringResource(stringLiteral: ""))))
}

@MainActor @inline(never)
private func chart96(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    AnyChartContent(renderChartContent(node.view(0), tokens).accessibilityLabel((node.string(1) ?? "")))
}

@MainActor @inline(never)
private func chart98(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    AnyChartContent(renderChartContent(node.view(0), tokens).accessibilityValue(isolatedText(node.key(1, tokens) ?? LocalizedStringKey(""))))
}

@MainActor @inline(never)
private func chart99(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    AnyChartContent(renderChartContent(node.view(0), tokens).accessibilityValue((node.resource(1) ?? LocalizedStringResource(stringLiteral: ""))))
}

@MainActor @inline(never)
private func chart100(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    AnyChartContent(renderChartContent(node.view(0), tokens).accessibilityValue((node.string(1) ?? "")))
}

@MainActor @inline(never)
private func chart102(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    AnyChartContent(renderChartContent(node.view(0), tokens).alignsMarkStylesWithPlotArea((node.bool(1) ?? true)))
}

@MainActor @inline(never)
private func chart104(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    AnyChartContent(renderChartContent(node.view(0), tokens).annotation(position: (valueArgument_AnnotationPosition(node.argumentValue(1), tokens) ?? .automatic), alignment: (valueArgument_Alignment(node.argumentValue(2), tokens) ?? .center), spacing: node.cgFloat(3), content: { ChildViews(nodes: node.views(4), tokens: tokens) }))
}

@MainActor @inline(never)
private func chart106(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    AnyChartContent(renderChartContent(node.view(0), tokens).annotation(position: (valueArgument_AnnotationPosition(node.argumentValue(1), tokens) ?? .automatic), alignment: (valueArgument_Alignment(node.argumentValue(2), tokens) ?? .center), spacing: node.cgFloat(3), overflowResolution: (valueArgument_AnnotationOverflowResolution(node.argumentValue(4), tokens) ?? value_AnnotationOverflowResolution(0, tokens)), content: { ChildViews(nodes: node.views(5), tokens: tokens) }))
}

@MainActor @inline(never)
private func chart107(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    AnyChartContent(renderChartContent(node.view(0), tokens).blur(radius: (node.cgFloat(1) ?? 0)))
}

@MainActor @inline(never)
private func chart108(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    AnyChartContent(renderChartContent(node.view(0), tokens).clipShape(shapeArgument(node.view(1), tokens)))
}

@MainActor @inline(never)
private func chart109(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    AnyChartContent(renderChartContent(node.view(0), tokens).compositingLayer())
}

@MainActor @inline(never)
private func chart111(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    AnyChartContent(renderChartContent(node.view(0), tokens).cornerRadius((node.cgFloat(1) ?? 0), style: (valueArgument_RoundedCornerStyle(node.argumentValue(2), tokens) ?? .continuous)))
}

@MainActor @inline(never)
private func chart112(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    AnyChartContent(renderChartContent(node.view(0), tokens).foregroundStyle((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens))))
}

@MainActor @inline(never)
private func chart113(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch (node.plottableKind(1)) {
    case (.string): return AnyChartContent(renderChartContent(node.view(0), tokens).foregroundStyle(by: node.plottable(1, as: String.self)))
    case (.int): return AnyChartContent(renderChartContent(node.view(0), tokens).foregroundStyle(by: node.plottable(1, as: Int.self)))
    default: return AnyChartContent(renderChartContent(node.view(0), tokens).foregroundStyle(by: node.plottable(1, as: Double.self)))
    }
}

@MainActor @inline(never)
private func chart114(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    AnyChartContent(renderChartContent(node.view(0), tokens).interpolationMethod((valueArgument_InterpolationMethod(node.argumentValue(1), tokens) ?? value_InterpolationMethod(0, tokens))))
}

@MainActor @inline(never)
private func chart116(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch (node.plottableKind(1)) {
    case (.string): return AnyChartContent(renderChartContent(node.view(0), tokens).lineStyle(by: node.plottable(1, as: String.self)))
    case (.int): return AnyChartContent(renderChartContent(node.view(0), tokens).lineStyle(by: node.plottable(1, as: Int.self)))
    default: return AnyChartContent(renderChartContent(node.view(0), tokens).lineStyle(by: node.plottable(1, as: Double.self)))
    }
}

@MainActor @inline(never)
private func chart117(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    AnyChartContent(renderChartContent(node.view(0), tokens).mask(content: { ChartChildren(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func chart119(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    AnyChartContent(renderChartContent(node.view(0), tokens).offset(x: (node.cgFloat(1) ?? 0), y: (node.cgFloat(2) ?? 0)))
}

@MainActor @inline(never)
private func chart120(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    AnyChartContent(renderChartContent(node.view(0), tokens).offset(x: (node.cgFloat(1) ?? 0), yStart: (node.cgFloat(2) ?? 0), yEnd: (node.cgFloat(3) ?? 0)))
}

@MainActor @inline(never)
private func chart121(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    AnyChartContent(renderChartContent(node.view(0), tokens).offset(xStart: (node.cgFloat(1) ?? 0), xEnd: (node.cgFloat(2) ?? 0), y: (node.cgFloat(3) ?? 0)))
}

@MainActor @inline(never)
private func chart122(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    AnyChartContent(renderChartContent(node.view(0), tokens).offset(xStart: (node.cgFloat(1) ?? 0), xEnd: (node.cgFloat(2) ?? 0), yStart: (node.cgFloat(3) ?? 0), yEnd: (node.cgFloat(4) ?? 0)))
}

@MainActor @inline(never)
private func chart123(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    AnyChartContent(renderChartContent(node.view(0), tokens).opacity((node.double(1) ?? 0)))
}

@MainActor @inline(never)
private func chart124(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch (node.plottableKind(1)) {
    case (.string): return AnyChartContent(renderChartContent(node.view(0), tokens).position(by: node.plottable(1, as: String.self), axis: valueArgument_Axis(node.argumentValue(2), tokens), span: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    case (.int): return AnyChartContent(renderChartContent(node.view(0), tokens).position(by: node.plottable(1, as: Int.self), axis: valueArgument_Axis(node.argumentValue(2), tokens), span: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    default: return AnyChartContent(renderChartContent(node.view(0), tokens).position(by: node.plottable(1, as: Double.self), axis: valueArgument_Axis(node.argumentValue(2), tokens), span: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    }
}

@MainActor @inline(never)
private func chart125(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    AnyChartContent(renderChartContent(node.view(0), tokens).shadow(color: (valueArgument_Color(node.argumentValue(1), tokens) ?? Color(.sRGBLinear, white: 0, opacity: 0.33)), radius: (node.cgFloat(2) ?? 0), x: (node.cgFloat(3) ?? 0), y: (node.cgFloat(4) ?? 0)))
}

@MainActor @inline(never)
private func chart127(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch (node.plottableKind(1)) {
    case (.string): return AnyChartContent(renderChartContent(node.view(0), tokens).symbol(by: node.plottable(1, as: String.self)))
    case (.int): return AnyChartContent(renderChartContent(node.view(0), tokens).symbol(by: node.plottable(1, as: Int.self)))
    default: return AnyChartContent(renderChartContent(node.view(0), tokens).symbol(by: node.plottable(1, as: Double.self)))
    }
}

@MainActor @inline(never)
private func chart128(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    AnyChartContent(renderChartContent(node.view(0), tokens).symbol(symbol: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func chart129(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    AnyChartContent(renderChartContent(node.view(0), tokens).symbolSize((node.cgFloat(1) ?? 0)))
}

@MainActor @inline(never)
private func chart131(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch (node.plottableKind(1)) {
    case (.string): return AnyChartContent(renderChartContent(node.view(0), tokens).symbolSize(by: node.plottable(1, as: String.self)))
    case (.int): return AnyChartContent(renderChartContent(node.view(0), tokens).symbolSize(by: node.plottable(1, as: Int.self)))
    default: return AnyChartContent(renderChartContent(node.view(0), tokens).symbolSize(by: node.plottable(1, as: Double.self)))
    }
}

@MainActor @inline(never)
private func chart132(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    AnyChartContent(renderChartContent(node.view(0), tokens).zIndex((node.double(1) ?? 0)))
}

@MainActor @inline(never)
private func view133(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Circle.circle)
}

@MainActor @inline(never)
private func view134(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Circle())
}

@MainActor @inline(never)
private func value135(_ node: ViewNode, _ tokens: RenderContext) -> Color? {
    valueArgument_Color(node.argumentValue(0), tokens)?.exposureAdjust((node.double(1) ?? 0))
}

@MainActor @inline(never)
private func value136(_ node: ViewNode, _ tokens: RenderContext) -> Color? {
    valueArgument_Color(node.argumentValue(0), tokens)?.headroom(node.double(1))
}

@MainActor @inline(never)
private func view137(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Color((node.string(0) ?? ""), bundle: programResourceBundle))
}

@MainActor @inline(never)
private func value137(_ node: ViewNode, _ tokens: RenderContext) -> Color? {
    Color((node.string(0) ?? ""), bundle: programResourceBundle)
}

@MainActor @inline(never)
private func view139(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Color((valueArgument_Color_RGBColorSpace(node.argumentValue(0), tokens) ?? .sRGB), red: (node.double(1) ?? 0), green: (node.double(2) ?? 0), blue: (node.double(3) ?? 0), opacity: (node.double(4) ?? 1)))
}

@MainActor @inline(never)
private func value139(_ node: ViewNode, _ tokens: RenderContext) -> Color? {
    Color((valueArgument_Color_RGBColorSpace(node.argumentValue(0), tokens) ?? .sRGB), red: (node.double(1) ?? 0), green: (node.double(2) ?? 0), blue: (node.double(3) ?? 0), opacity: (node.double(4) ?? 1))
}

@MainActor @inline(never)
private func view140(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Color((valueArgument_Color_RGBColorSpace(node.argumentValue(0), tokens) ?? .sRGB), white: (node.double(1) ?? 0), opacity: (node.double(2) ?? 1)))
}

@MainActor @inline(never)
private func value140(_ node: ViewNode, _ tokens: RenderContext) -> Color? {
    Color((valueArgument_Color_RGBColorSpace(node.argumentValue(0), tokens) ?? .sRGB), white: (node.double(1) ?? 0), opacity: (node.double(2) ?? 1))
}

@MainActor @inline(never)
private func view141(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Color((valueArgument_ShapeStyleColor(node.argumentValue(0), tokens) ?? value_ShapeStyleColor(0, tokens))))
}

@MainActor @inline(never)
private func value141(_ node: ViewNode, _ tokens: RenderContext) -> Color? {
    Color((valueArgument_ShapeStyleColor(node.argumentValue(0), tokens) ?? value_ShapeStyleColor(0, tokens)))
}

@MainActor @inline(never)
private func view143(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Color(hue: (node.double(0) ?? 0), saturation: (node.double(1) ?? 0), brightness: (node.double(2) ?? 0), opacity: (node.double(3) ?? 1)))
}

@MainActor @inline(never)
private func value143(_ node: ViewNode, _ tokens: RenderContext) -> Color? {
    Color(hue: (node.double(0) ?? 0), saturation: (node.double(1) ?? 0), brightness: (node.double(2) ?? 0), opacity: (node.double(3) ?? 1))
}

@MainActor @inline(never)
private func value146(_ node: ViewNode, _ tokens: RenderContext) -> Color? {
    valueArgument_Color(node.argumentValue(0), tokens)?.mix(with: (valueArgument_Color(node.argumentValue(1), tokens) ?? value_Color(0, tokens)), by: (node.double(2) ?? 0), in: (valueArgument_Gradient_ColorSpace(node.argumentValue(3), tokens) ?? .perceptual))
}

@MainActor @inline(never)
private func value147(_ node: ViewNode, _ tokens: RenderContext) -> Color? {
    valueArgument_Color(node.argumentValue(0), tokens)?.opacity((node.double(1) ?? 0))
}

@MainActor @inline(never)
private func view148(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(ConcentricRectangle())
}

@MainActor @inline(never)
private func view149(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(ConcentricRectangle(corners: (valueArgument_Edge_Corner_Style(node.argumentValue(0), tokens) ?? value_Edge_Corner_Style(0, tokens)), isUniform: (node.bool(1) ?? false)))
}

@MainActor @inline(never)
private func view150(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(ConcentricRectangle(topLeadingCorner: (valueArgument_Edge_Corner_Style(node.argumentValue(0), tokens) ?? .concentric), topTrailingCorner: (valueArgument_Edge_Corner_Style(node.argumentValue(1), tokens) ?? .concentric), bottomLeadingCorner: (valueArgument_Edge_Corner_Style(node.argumentValue(2), tokens) ?? .concentric), bottomTrailingCorner: (valueArgument_Edge_Corner_Style(node.argumentValue(3), tokens) ?? .concentric)))
}

@MainActor @inline(never)
private func view151(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(ConcentricRectangle(uniformBottomCorners: (valueArgument_Edge_Corner_Style(node.argumentValue(0), tokens) ?? .concentric), topLeadingCorner: (valueArgument_Edge_Corner_Style(node.argumentValue(1), tokens) ?? .concentric), topTrailingCorner: (valueArgument_Edge_Corner_Style(node.argumentValue(2), tokens) ?? .concentric)))
}

@MainActor @inline(never)
private func view152(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(ConcentricRectangle(uniformLeadingCorners: (valueArgument_Edge_Corner_Style(node.argumentValue(0), tokens) ?? .concentric), topTrailingCorner: (valueArgument_Edge_Corner_Style(node.argumentValue(1), tokens) ?? .concentric), bottomTrailingCorner: (valueArgument_Edge_Corner_Style(node.argumentValue(2), tokens) ?? .concentric)))
}

@MainActor @inline(never)
private func view153(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(ConcentricRectangle(uniformLeadingCorners: (valueArgument_Edge_Corner_Style(node.argumentValue(0), tokens) ?? .concentric), uniformTrailingCorners: (valueArgument_Edge_Corner_Style(node.argumentValue(1), tokens) ?? .concentric)))
}

@MainActor @inline(never)
private func view154(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(ConcentricRectangle(uniformTopCorners: (valueArgument_Edge_Corner_Style(node.argumentValue(0), tokens) ?? .concentric), bottomLeadingCorner: (valueArgument_Edge_Corner_Style(node.argumentValue(1), tokens) ?? .concentric), bottomTrailingCorner: (valueArgument_Edge_Corner_Style(node.argumentValue(2), tokens) ?? .concentric)))
}

@MainActor @inline(never)
private func view155(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(ConcentricRectangle(uniformTopCorners: (valueArgument_Edge_Corner_Style(node.argumentValue(0), tokens) ?? .concentric), uniformBottomCorners: (valueArgument_Edge_Corner_Style(node.argumentValue(1), tokens) ?? .concentric)))
}

@MainActor @inline(never)
private func view156(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(ConcentricRectangle(uniformTrailingCorners: (valueArgument_Edge_Corner_Style(node.argumentValue(0), tokens) ?? .concentric), topLeadingCorner: (valueArgument_Edge_Corner_Style(node.argumentValue(1), tokens) ?? .concentric), bottomLeadingCorner: (valueArgument_Edge_Corner_Style(node.argumentValue(2), tokens) ?? .concentric)))
}

@MainActor @inline(never)
private func view157(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(ConcentricRectangle.rect(corners: (valueArgument_Edge_Corner_Style(node.argumentValue(0), tokens) ?? value_Edge_Corner_Style(0, tokens)), isUniform: (node.bool(1) ?? false)))
}

@MainActor @inline(never)
private func view158(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(ConcentricRectangle.rect(topLeadingCorner: (valueArgument_Edge_Corner_Style(node.argumentValue(0), tokens) ?? value_Edge_Corner_Style(0, tokens)), topTrailingCorner: (valueArgument_Edge_Corner_Style(node.argumentValue(1), tokens) ?? value_Edge_Corner_Style(0, tokens)), bottomLeadingCorner: (valueArgument_Edge_Corner_Style(node.argumentValue(2), tokens) ?? value_Edge_Corner_Style(0, tokens)), bottomTrailingCorner: (valueArgument_Edge_Corner_Style(node.argumentValue(3), tokens) ?? value_Edge_Corner_Style(0, tokens))))
}

@MainActor @inline(never)
private func view159(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(ConcentricRectangle.rect(uniformBottomCorners: (valueArgument_Edge_Corner_Style(node.argumentValue(0), tokens) ?? value_Edge_Corner_Style(0, tokens)), topLeadingCorner: (valueArgument_Edge_Corner_Style(node.argumentValue(1), tokens) ?? value_Edge_Corner_Style(0, tokens)), topTrailingCorner: (valueArgument_Edge_Corner_Style(node.argumentValue(2), tokens) ?? value_Edge_Corner_Style(0, tokens))))
}

@MainActor @inline(never)
private func view160(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(ConcentricRectangle.rect(uniformLeadingCorners: (valueArgument_Edge_Corner_Style(node.argumentValue(0), tokens) ?? value_Edge_Corner_Style(0, tokens)), topTrailingCorner: (valueArgument_Edge_Corner_Style(node.argumentValue(1), tokens) ?? value_Edge_Corner_Style(0, tokens)), bottomTrailingCorner: (valueArgument_Edge_Corner_Style(node.argumentValue(2), tokens) ?? value_Edge_Corner_Style(0, tokens))))
}

@MainActor @inline(never)
private func view161(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(ConcentricRectangle.rect(uniformLeadingCorners: (valueArgument_Edge_Corner_Style(node.argumentValue(0), tokens) ?? value_Edge_Corner_Style(0, tokens)), uniformTrailingCorners: (valueArgument_Edge_Corner_Style(node.argumentValue(1), tokens) ?? value_Edge_Corner_Style(0, tokens))))
}

@MainActor @inline(never)
private func view162(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(ConcentricRectangle.rect(uniformTopCorners: (valueArgument_Edge_Corner_Style(node.argumentValue(0), tokens) ?? value_Edge_Corner_Style(0, tokens)), bottomLeadingCorner: (valueArgument_Edge_Corner_Style(node.argumentValue(1), tokens) ?? value_Edge_Corner_Style(0, tokens)), bottomTrailingCorner: (valueArgument_Edge_Corner_Style(node.argumentValue(2), tokens) ?? value_Edge_Corner_Style(0, tokens))))
}

@MainActor @inline(never)
private func view163(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(ConcentricRectangle.rect(uniformTopCorners: (valueArgument_Edge_Corner_Style(node.argumentValue(0), tokens) ?? value_Edge_Corner_Style(0, tokens)), uniformBottomCorners: (valueArgument_Edge_Corner_Style(node.argumentValue(1), tokens) ?? value_Edge_Corner_Style(0, tokens))))
}

@MainActor @inline(never)
private func view164(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(ConcentricRectangle.rect(uniformTrailingCorners: (valueArgument_Edge_Corner_Style(node.argumentValue(0), tokens) ?? value_Edge_Corner_Style(0, tokens)), topLeadingCorner: (valueArgument_Edge_Corner_Style(node.argumentValue(1), tokens) ?? value_Edge_Corner_Style(0, tokens)), bottomLeadingCorner: (valueArgument_Edge_Corner_Style(node.argumentValue(2), tokens) ?? value_Edge_Corner_Style(0, tokens))))
}

@MainActor @inline(never)
private func view165(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(ContainerRelativeShape.containerRelative)
}

@MainActor @inline(never)
private func view166(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(ContainerRelativeShape())
}

@MainActor @inline(never)
private func value167(_ node: ViewNode, _ tokens: RenderContext) -> ContentTransition? {
    ContentTransition.numericText(countsDown: (node.bool(0) ?? false))
}

@MainActor @inline(never)
private func value168(_ node: ViewNode, _ tokens: RenderContext) -> ContentTransition? {
    ContentTransition.numericText(value: (node.double(0) ?? 0))
}

@MainActor @inline(never)
private func view175(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(ContentUnavailableView(label: { ChildViews(nodes: node.views(0), tokens: tokens) }, description: { ChildViews(nodes: node.views(1), tokens: tokens) }, actions: { ChildViews(nodes: node.views(2), tokens: tokens) }))
}

@MainActor @inline(never)
private func view176(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(ControlGroup(content: { ChildViews(nodes: node.views(1), tokens: tokens) }, label: { isolatedText(node.key(0, tokens) ?? LocalizedStringKey("")) }))
}

@MainActor @inline(never)
private func view178(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(ControlGroup(content: { ChildViews(nodes: node.views(2), tokens: tokens) }, label: { Label(title: { isolatedText(node.key(0, tokens) ?? LocalizedStringKey("")) }, icon: { Image(systemName: (node.string(1) ?? "")) }) }))
}

@MainActor @inline(never)
private func view179(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(ControlGroup((node.resource(0) ?? LocalizedStringResource(stringLiteral: "")), content: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view181(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(ControlGroup((node.resource(0) ?? LocalizedStringResource(stringLiteral: "")), systemImage: (node.string(1) ?? ""), content: { ChildViews(nodes: node.views(2), tokens: tokens) }))
}

@MainActor @inline(never)
private func view182(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(ControlGroup((node.string(0) ?? ""), content: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view184(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(ControlGroup((node.string(0) ?? ""), systemImage: (node.string(1) ?? ""), content: { ChildViews(nodes: node.views(2), tokens: tokens) }))
}

@MainActor @inline(never)
private func view186(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(ControlGroup(content: { ChildViews(nodes: node.views(0), tokens: tokens) }))
}

@MainActor @inline(never)
private func view187(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(ControlGroup(content: { ChildViews(nodes: node.views(0), tokens: tokens) }, label: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view188(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(DefaultGlassEffectShape())
}

@MainActor @inline(never)
private func view189(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(DisclosureGroup(content: { ChildViews(nodes: node.views(1), tokens: tokens) }, label: { isolatedText(node.key(0, tokens) ?? LocalizedStringKey("")) }))
}

@MainActor @inline(never)
private func view191(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(DisclosureGroup((node.resource(0) ?? LocalizedStringResource(stringLiteral: "")), content: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view193(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(DisclosureGroup((node.string(0) ?? ""), content: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view195(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(DisclosureGroup(content: { ChildViews(nodes: node.views(0), tokens: tokens) }, label: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view197(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Divider())
}

@MainActor @inline(never)
private func value198(_ node: ViewNode, _ tokens: RenderContext) -> EdgeInsets? {
    EdgeInsets()
}

@MainActor @inline(never)
private func value200(_ node: ViewNode, _ tokens: RenderContext) -> EdgeInsets? {
    EdgeInsets(top: (node.cgFloat(0) ?? 0), leading: (node.cgFloat(1) ?? 0), bottom: (node.cgFloat(2) ?? 0), trailing: (node.cgFloat(3) ?? 0))
}

#if os(iOS)
@MainActor @inline(never)
private func view201(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(EditButton())
}
#endif

@MainActor @inline(never)
private func view202(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Ellipse.ellipse)
}

@MainActor @inline(never)
private func view203(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Ellipse())
}

@MainActor @inline(never)
private func value204(_ node: ViewNode, _ tokens: RenderContext) -> EllipticalGradient? {
    EllipticalGradient.ellipticalGradient((valueArgument_Gradient(node.argumentValue(0), tokens) ?? Gradient(colors: [])), center: (valueArgument_UnitPoint(node.argumentValue(1), tokens) ?? .center), startRadiusFraction: (node.cgFloat(2) ?? 0), endRadiusFraction: (node.cgFloat(3) ?? 0.5))
}

@MainActor @inline(never)
private func value205(_ node: ViewNode, _ tokens: RenderContext) -> EllipticalGradient? {
    EllipticalGradient.ellipticalGradient(colors: (node.values(0, tokens, valueArgument_Color) ?? []), center: (valueArgument_UnitPoint(node.argumentValue(1), tokens) ?? .center), startRadiusFraction: (node.cgFloat(2) ?? 0), endRadiusFraction: (node.cgFloat(3) ?? 0.5))
}

@MainActor @inline(never)
private func view207(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(EllipticalGradient(colors: (node.values(0, tokens, valueArgument_Color) ?? []), center: (valueArgument_UnitPoint(node.argumentValue(1), tokens) ?? .center), startRadiusFraction: (node.cgFloat(2) ?? 0), endRadiusFraction: (node.cgFloat(3) ?? 0.5)))
}

@MainActor @inline(never)
private func view208(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(EllipticalGradient(gradient: (valueArgument_Gradient(node.argumentValue(0), tokens) ?? Gradient(colors: [])), center: (valueArgument_UnitPoint(node.argumentValue(1), tokens) ?? .center), startRadiusFraction: (node.cgFloat(2) ?? 0), endRadiusFraction: (node.cgFloat(3) ?? 0.5)))
}

@MainActor @inline(never)
private func view210(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(EmptyView())
}

@MainActor @inline(never)
private func value211(_ node: ViewNode, _ tokens: RenderContext) -> Font? {
    valueArgument_Font(node.argumentValue(0), tokens)?.bold()
}

@MainActor @inline(never)
private func value212(_ node: ViewNode, _ tokens: RenderContext) -> Font? {
    valueArgument_Font(node.argumentValue(0), tokens)?.bold((node.bool(1) ?? false))
}

@MainActor @inline(never)
private func value213(_ node: ViewNode, _ tokens: RenderContext) -> Font? {
    valueArgument_Font(node.argumentValue(0), tokens)?.italic()
}

@MainActor @inline(never)
private func value214(_ node: ViewNode, _ tokens: RenderContext) -> Font? {
    valueArgument_Font(node.argumentValue(0), tokens)?.italic((node.bool(1) ?? false))
}

@MainActor @inline(never)
private func value215(_ node: ViewNode, _ tokens: RenderContext) -> Font? {
    valueArgument_Font(node.argumentValue(0), tokens)?.leading((valueArgument_Font_Leading(node.argumentValue(1), tokens) ?? value_Font_Leading(0, tokens)))
}

@MainActor @inline(never)
private func value216(_ node: ViewNode, _ tokens: RenderContext) -> Font? {
    valueArgument_Font(node.argumentValue(0), tokens)?.lowercaseSmallCaps()
}

@MainActor @inline(never)
private func value217(_ node: ViewNode, _ tokens: RenderContext) -> Font? {
    valueArgument_Font(node.argumentValue(0), tokens)?.lowercaseSmallCaps((node.bool(1) ?? false))
}

@MainActor @inline(never)
private func value218(_ node: ViewNode, _ tokens: RenderContext) -> Font? {
    valueArgument_Font(node.argumentValue(0), tokens)?.monospaced()
}

@MainActor @inline(never)
private func value219(_ node: ViewNode, _ tokens: RenderContext) -> Font? {
    valueArgument_Font(node.argumentValue(0), tokens)?.monospaced((node.bool(1) ?? false))
}

@MainActor @inline(never)
private func value220(_ node: ViewNode, _ tokens: RenderContext) -> Font? {
    valueArgument_Font(node.argumentValue(0), tokens)?.monospacedDigit()
}

@MainActor @inline(never)
private func value221(_ node: ViewNode, _ tokens: RenderContext) -> Font? {
    valueArgument_Font(node.argumentValue(0), tokens)?.pointSize((node.cgFloat(1) ?? 0))
}

@MainActor @inline(never)
private func value222(_ node: ViewNode, _ tokens: RenderContext) -> Font? {
    valueArgument_Font(node.argumentValue(0), tokens)?.scaled(by: (node.cgFloat(1) ?? 0))
}

@MainActor @inline(never)
private func value223(_ node: ViewNode, _ tokens: RenderContext) -> Font? {
    valueArgument_Font(node.argumentValue(0), tokens)?.smallCaps()
}

@MainActor @inline(never)
private func value224(_ node: ViewNode, _ tokens: RenderContext) -> Font? {
    valueArgument_Font(node.argumentValue(0), tokens)?.smallCaps((node.bool(1) ?? false))
}

@MainActor @inline(never)
private func value225(_ node: ViewNode, _ tokens: RenderContext) -> Font? {
    Font.system((valueArgument_Font_TextStyle(node.argumentValue(0), tokens) ?? value_Font_TextStyle(0, tokens)), design: (valueArgument_Font_Design(node.argumentValue(1), tokens) ?? .default))
}

@MainActor @inline(never)
private func value226(_ node: ViewNode, _ tokens: RenderContext) -> Font? {
    Font.system((valueArgument_Font_TextStyle(node.argumentValue(0), tokens) ?? value_Font_TextStyle(0, tokens)), design: valueArgument_Font_Design(node.argumentValue(1), tokens), weight: valueArgument_Font_Weight(node.argumentValue(2), tokens))
}

@MainActor @inline(never)
private func value227(_ node: ViewNode, _ tokens: RenderContext) -> Font? {
    Font.system(size: (node.cgFloat(0) ?? 0), weight: (valueArgument_Font_Weight(node.argumentValue(1), tokens) ?? .regular), design: (valueArgument_Font_Design(node.argumentValue(2), tokens) ?? .default))
}

@MainActor @inline(never)
private func value228(_ node: ViewNode, _ tokens: RenderContext) -> Font? {
    Font.system(size: (node.cgFloat(0) ?? 0), weight: valueArgument_Font_Weight(node.argumentValue(1), tokens), design: valueArgument_Font_Design(node.argumentValue(2), tokens))
}

@MainActor @inline(never)
private func value229(_ node: ViewNode, _ tokens: RenderContext) -> Font? {
    valueArgument_Font(node.argumentValue(0), tokens)?.uppercaseSmallCaps()
}

@MainActor @inline(never)
private func value230(_ node: ViewNode, _ tokens: RenderContext) -> Font? {
    valueArgument_Font(node.argumentValue(0), tokens)?.uppercaseSmallCaps((node.bool(1) ?? false))
}

@MainActor @inline(never)
private func value231(_ node: ViewNode, _ tokens: RenderContext) -> Font? {
    valueArgument_Font(node.argumentValue(0), tokens)?.weight((valueArgument_Font_Weight(node.argumentValue(1), tokens) ?? value_Font_Weight(0, tokens)))
}

@MainActor @inline(never)
private func value232(_ node: ViewNode, _ tokens: RenderContext) -> Font? {
    valueArgument_Font(node.argumentValue(0), tokens)?.width((valueArgument_Font_Width(node.argumentValue(1), tokens) ?? value_Font_Width(0, tokens)))
}

@MainActor @inline(never)
private func view234(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Form(content: { ChildViews(nodes: node.views(0), tokens: tokens) }))
}

@MainActor @inline(never)
private func view235(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Gauge(value: (node.double(0) ?? 0), in: (node.doubleRange(1) ?? 0...1), label: { ChildViews(nodes: node.views(2), tokens: tokens) }))
}

@MainActor @inline(never)
private func view236(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Gauge(value: (node.double(0) ?? 0), in: (node.doubleRange(1) ?? 0...1), label: { ChildViews(nodes: node.views(2), tokens: tokens) }, currentValueLabel: { ChildViews(nodes: node.views(3), tokens: tokens) }))
}

@MainActor @inline(never)
private func view237(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Gauge(value: (node.double(0) ?? 0), in: (node.doubleRange(1) ?? 0...1), label: { ChildViews(nodes: node.views(2), tokens: tokens) }, currentValueLabel: { ChildViews(nodes: node.views(3), tokens: tokens) }, markedValueLabels: { ChildViews(nodes: node.views(4), tokens: tokens) }))
}

@MainActor @inline(never)
private func view238(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Gauge(value: (node.double(0) ?? 0), in: (node.doubleRange(1) ?? 0...1), label: { ChildViews(nodes: node.views(2), tokens: tokens) }, currentValueLabel: { ChildViews(nodes: node.views(3), tokens: tokens) }, minimumValueLabel: { ChildViews(nodes: node.views(4), tokens: tokens) }, maximumValueLabel: { ChildViews(nodes: node.views(5), tokens: tokens) }))
}

@MainActor @inline(never)
private func view239(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Gauge(value: (node.double(0) ?? 0), in: (node.doubleRange(1) ?? 0...1), label: { ChildViews(nodes: node.views(2), tokens: tokens) }, currentValueLabel: { ChildViews(nodes: node.views(3), tokens: tokens) }, minimumValueLabel: { ChildViews(nodes: node.views(4), tokens: tokens) }, maximumValueLabel: { ChildViews(nodes: node.views(5), tokens: tokens) }, markedValueLabels: { ChildViews(nodes: node.views(6), tokens: tokens) }))
}

@MainActor @inline(never)
private func view240(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(GlassEffectContainer(spacing: node.cgFloat(0), content: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func value241(_ node: ViewNode, _ tokens: RenderContext) -> Gradient? {
    Gradient(colors: (node.values(0, tokens, valueArgument_Color) ?? []))
}

@MainActor @inline(never)
private func view243(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Grid(alignment: (valueArgument_Alignment(node.argumentValue(0), tokens) ?? .center), horizontalSpacing: node.cgFloat(1), verticalSpacing: node.cgFloat(2), content: { ChildViews(nodes: node.views(3), tokens: tokens) }))
}

@MainActor @inline(never)
private func value244(_ node: ViewNode, _ tokens: RenderContext) -> GridItem.Size? {
    GridItem.Size.adaptive(minimum: (node.cgFloat(0) ?? 0), maximum: (node.cgFloat(1) ?? .infinity))
}

@MainActor @inline(never)
private func value245(_ node: ViewNode, _ tokens: RenderContext) -> GridItem.Size? {
    GridItem.Size.fixed((node.cgFloat(0) ?? 0))
}

@MainActor @inline(never)
private func value246(_ node: ViewNode, _ tokens: RenderContext) -> GridItem.Size? {
    GridItem.Size.flexible(minimum: (node.cgFloat(0) ?? 10), maximum: (node.cgFloat(1) ?? .infinity))
}

@MainActor @inline(never)
private func value247(_ node: ViewNode, _ tokens: RenderContext) -> GridItem? {
    GridItem((valueArgument_GridItem_Size(node.argumentValue(0), tokens) ?? .flexible()), spacing: node.cgFloat(1), alignment: valueArgument_Alignment(node.argumentValue(2), tokens))
}

@MainActor @inline(never)
private func view248(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(GridRow(alignment: valueArgument_VerticalAlignment(node.argumentValue(0), tokens), content: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view249(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Group(content: { ChildViews(nodes: node.views(0), tokens: tokens) }))
}

@MainActor @inline(never)
private func view252(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(GroupBox(content: { ChildViews(nodes: node.views(1), tokens: tokens) }, label: { isolatedText(node.key(0, tokens) ?? LocalizedStringKey("")) }))
}

@MainActor @inline(never)
private func view253(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(GroupBox((node.resource(0) ?? LocalizedStringResource(stringLiteral: "")), content: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view254(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(GroupBox((node.string(0) ?? ""), content: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view256(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(GroupBox(content: { ChildViews(nodes: node.views(0), tokens: tokens) }))
}

@MainActor @inline(never)
private func view257(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(GroupBox(content: { ChildViews(nodes: node.views(0), tokens: tokens) }, label: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view259(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(HStack(alignment: (valueArgument_VerticalAlignment(node.argumentValue(0), tokens) ?? .center), spacing: node.cgFloat(1), content: { ChildViews(nodes: node.views(2), tokens: tokens) }))
}

@MainActor @inline(never)
private func image260(_ node: ViewNode, _ tokens: RenderContext) -> Image {
    renderImage(node.view(0), tokens).allowedDynamicRange(valueArgument_Image_DynamicRange(node.argumentValue(1), tokens))
}

@MainActor @inline(never)
private func image261(_ node: ViewNode, _ tokens: RenderContext) -> Image {
    renderImage(node.view(0), tokens).antialiased((node.bool(1) ?? false))
}

@MainActor @inline(never)
private func image262(_ node: ViewNode, _ tokens: RenderContext) -> Image {
    Image((node.string(0) ?? ""), bundle: programResourceBundle)
}

@MainActor @inline(never)
private func image264(_ node: ViewNode, _ tokens: RenderContext) -> Image {
    Image((node.string(0) ?? ""), variableValue: node.double(1), bundle: programResourceBundle)
}

@MainActor @inline(never)
private func image270(_ node: ViewNode, _ tokens: RenderContext) -> Image {
    Image(decorative: (node.string(0) ?? ""), bundle: programResourceBundle)
}

@MainActor @inline(never)
private func image271(_ node: ViewNode, _ tokens: RenderContext) -> Image {
    Image(decorative: (node.string(0) ?? ""), variableValue: node.double(1), bundle: programResourceBundle)
}

@MainActor @inline(never)
private func image275(_ node: ViewNode, _ tokens: RenderContext) -> Image {
    Image(systemName: (node.string(0) ?? ""))
}

@MainActor @inline(never)
private func image276(_ node: ViewNode, _ tokens: RenderContext) -> Image {
    Image(systemName: (node.string(0) ?? ""), variableValue: node.double(1))
}

@MainActor @inline(never)
private func image278(_ node: ViewNode, _ tokens: RenderContext) -> Image {
    renderImage(node.view(0), tokens).interpolation((valueArgument_Image_Interpolation(node.argumentValue(1), tokens) ?? value_Image_Interpolation(0, tokens)))
}

@MainActor @inline(never)
private func image279(_ node: ViewNode, _ tokens: RenderContext) -> Image {
    renderImage(node.view(0), tokens).renderingMode(valueArgument_Image_TemplateRenderingMode(node.argumentValue(1), tokens))
}

@MainActor @inline(never)
private func image280(_ node: ViewNode, _ tokens: RenderContext) -> Image {
    renderImage(node.view(0), tokens).resizable(capInsets: (valueArgument_EdgeInsets(node.argumentValue(1), tokens) ?? EdgeInsets()), resizingMode: (valueArgument_Image_ResizingMode(node.argumentValue(2), tokens) ?? .stretch))
}

@MainActor @inline(never)
private func image281(_ node: ViewNode, _ tokens: RenderContext) -> Image {
    renderImage(node.view(0), tokens).symbolColorRenderingMode(valueArgument_SymbolColorRenderingMode(node.argumentValue(1), tokens))
}

@MainActor @inline(never)
private func image282(_ node: ViewNode, _ tokens: RenderContext) -> Image {
    renderImage(node.view(0), tokens).symbolRenderingMode(valueArgument_SymbolRenderingMode(node.argumentValue(1), tokens))
}

@MainActor @inline(never)
private func image283(_ node: ViewNode, _ tokens: RenderContext) -> Image {
    renderImage(node.view(0), tokens).symbolVariableValueMode(valueArgument_SymbolVariableValueMode(node.argumentValue(1), tokens))
}

@MainActor @inline(never)
private func view284(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    let shape = node.view(0)
    switch shape.api {
    case 85: return AnyView(shape85(shape, tokens).strokeBorder((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 86: return AnyView(shape86(shape, tokens).strokeBorder((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 87: return AnyView(shape87(shape, tokens).strokeBorder((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 88: return AnyView(shape88(shape, tokens).strokeBorder((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 133: return AnyView(shape133(shape, tokens).strokeBorder((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 134: return AnyView(shape134(shape, tokens).strokeBorder((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 165: return AnyView(shape165(shape, tokens).strokeBorder((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 166: return AnyView(shape166(shape, tokens).strokeBorder((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 202: return AnyView(shape202(shape, tokens).strokeBorder((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 203: return AnyView(shape203(shape, tokens).strokeBorder((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 414: return AnyView(shape414(shape, tokens).strokeBorder((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 415: return AnyView(shape415(shape, tokens).strokeBorder((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 426: return AnyView(shape426(shape, tokens).strokeBorder((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 428: return AnyView(shape428(shape, tokens).strokeBorder((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 591: if #available(macOS 27.0, iOS 27.0, *) { return AnyView(shape591(shape, tokens).strokeBorder((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true))) } else { return AnyView(EmptyView()) }
    case 614: return AnyView(shape614(shape, tokens).strokeBorder((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 616: return AnyView(shape616(shape, tokens).strokeBorder((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    default: return AnyView(EmptyView())
    }
}

@MainActor @inline(never)
private func view286(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    let shape = node.view(0)
    switch shape.api {
    case 85: return AnyView(shape85(shape, tokens).strokeBorder((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? AnyShapeStyle(.foreground)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 86: return AnyView(shape86(shape, tokens).strokeBorder((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? AnyShapeStyle(.foreground)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 87: return AnyView(shape87(shape, tokens).strokeBorder((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? AnyShapeStyle(.foreground)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 88: return AnyView(shape88(shape, tokens).strokeBorder((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? AnyShapeStyle(.foreground)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 133: return AnyView(shape133(shape, tokens).strokeBorder((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? AnyShapeStyle(.foreground)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 134: return AnyView(shape134(shape, tokens).strokeBorder((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? AnyShapeStyle(.foreground)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 165: return AnyView(shape165(shape, tokens).strokeBorder((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? AnyShapeStyle(.foreground)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 166: return AnyView(shape166(shape, tokens).strokeBorder((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? AnyShapeStyle(.foreground)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 202: return AnyView(shape202(shape, tokens).strokeBorder((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? AnyShapeStyle(.foreground)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 203: return AnyView(shape203(shape, tokens).strokeBorder((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? AnyShapeStyle(.foreground)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 414: return AnyView(shape414(shape, tokens).strokeBorder((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? AnyShapeStyle(.foreground)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 415: return AnyView(shape415(shape, tokens).strokeBorder((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? AnyShapeStyle(.foreground)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 426: return AnyView(shape426(shape, tokens).strokeBorder((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? AnyShapeStyle(.foreground)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 428: return AnyView(shape428(shape, tokens).strokeBorder((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? AnyShapeStyle(.foreground)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 591: if #available(macOS 27.0, iOS 27.0, *) { return AnyView(shape591(shape, tokens).strokeBorder((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? AnyShapeStyle(.foreground)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true))) } else { return AnyView(EmptyView()) }
    case 614: return AnyView(shape614(shape, tokens).strokeBorder((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? AnyShapeStyle(.foreground)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 616: return AnyView(shape616(shape, tokens).strokeBorder((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? AnyShapeStyle(.foreground)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    default: return AnyView(EmptyView())
    }
}

@MainActor @inline(never)
private func view288(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    let shape = node.view(0)
    switch shape.api {
    case 85: return AnyView(shape85(shape, tokens).strokeBorder(lineWidth: (node.cgFloat(1) ?? 1), antialiased: (node.bool(2) ?? true)))
    case 86: return AnyView(shape86(shape, tokens).strokeBorder(lineWidth: (node.cgFloat(1) ?? 1), antialiased: (node.bool(2) ?? true)))
    case 87: return AnyView(shape87(shape, tokens).strokeBorder(lineWidth: (node.cgFloat(1) ?? 1), antialiased: (node.bool(2) ?? true)))
    case 88: return AnyView(shape88(shape, tokens).strokeBorder(lineWidth: (node.cgFloat(1) ?? 1), antialiased: (node.bool(2) ?? true)))
    case 133: return AnyView(shape133(shape, tokens).strokeBorder(lineWidth: (node.cgFloat(1) ?? 1), antialiased: (node.bool(2) ?? true)))
    case 134: return AnyView(shape134(shape, tokens).strokeBorder(lineWidth: (node.cgFloat(1) ?? 1), antialiased: (node.bool(2) ?? true)))
    case 165: return AnyView(shape165(shape, tokens).strokeBorder(lineWidth: (node.cgFloat(1) ?? 1), antialiased: (node.bool(2) ?? true)))
    case 166: return AnyView(shape166(shape, tokens).strokeBorder(lineWidth: (node.cgFloat(1) ?? 1), antialiased: (node.bool(2) ?? true)))
    case 202: return AnyView(shape202(shape, tokens).strokeBorder(lineWidth: (node.cgFloat(1) ?? 1), antialiased: (node.bool(2) ?? true)))
    case 203: return AnyView(shape203(shape, tokens).strokeBorder(lineWidth: (node.cgFloat(1) ?? 1), antialiased: (node.bool(2) ?? true)))
    case 414: return AnyView(shape414(shape, tokens).strokeBorder(lineWidth: (node.cgFloat(1) ?? 1), antialiased: (node.bool(2) ?? true)))
    case 415: return AnyView(shape415(shape, tokens).strokeBorder(lineWidth: (node.cgFloat(1) ?? 1), antialiased: (node.bool(2) ?? true)))
    case 426: return AnyView(shape426(shape, tokens).strokeBorder(lineWidth: (node.cgFloat(1) ?? 1), antialiased: (node.bool(2) ?? true)))
    case 428: return AnyView(shape428(shape, tokens).strokeBorder(lineWidth: (node.cgFloat(1) ?? 1), antialiased: (node.bool(2) ?? true)))
    case 591: if #available(macOS 27.0, iOS 27.0, *) { return AnyView(shape591(shape, tokens).strokeBorder(lineWidth: (node.cgFloat(1) ?? 1), antialiased: (node.bool(2) ?? true))) } else { return AnyView(EmptyView()) }
    case 614: return AnyView(shape614(shape, tokens).strokeBorder(lineWidth: (node.cgFloat(1) ?? 1), antialiased: (node.bool(2) ?? true)))
    case 616: return AnyView(shape616(shape, tokens).strokeBorder(lineWidth: (node.cgFloat(1) ?? 1), antialiased: (node.bool(2) ?? true)))
    default: return AnyView(EmptyView())
    }
}

@MainActor @inline(never)
private func view290(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Label(title: { isolatedText(node.key(0, tokens) ?? LocalizedStringKey("")) }, icon: { Image(programImageResource((node.string(1) ?? ""))) }))
}

@MainActor @inline(never)
private func view292(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Label(title: { isolatedText(node.key(0, tokens) ?? LocalizedStringKey("")) }, icon: { Image(systemName: (node.string(1) ?? "")) }))
}

@MainActor @inline(never)
private func view293(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Label((node.resource(0) ?? LocalizedStringResource(stringLiteral: "")), image: programImageResource((node.string(1) ?? ""))))
}

@MainActor @inline(never)
private func view295(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Label((node.resource(0) ?? LocalizedStringResource(stringLiteral: "")), systemImage: (node.string(1) ?? "")))
}

@MainActor @inline(never)
private func view296(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Label((node.string(0) ?? ""), image: programImageResource((node.string(1) ?? ""))))
}

@MainActor @inline(never)
private func view298(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Label((node.string(0) ?? ""), systemImage: (node.string(1) ?? "")))
}

@MainActor @inline(never)
private func view300(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Label(title: { ChildViews(nodes: node.views(0), tokens: tokens) }, icon: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view301(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(LabeledContent(content: { ChildViews(nodes: node.views(1), tokens: tokens) }, label: { isolatedText(node.key(0, tokens) ?? LocalizedStringKey("")) }))
}

@MainActor @inline(never)
private func view302(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(LabeledContent(content: { Text(verbatim: (node.string(1) ?? "")) }, label: { isolatedText(node.key(0, tokens) ?? LocalizedStringKey("")) }))
}

@MainActor @inline(never)
private func view304(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(LabeledContent((node.resource(0) ?? LocalizedStringResource(stringLiteral: "")), content: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view305(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(LabeledContent((node.resource(0) ?? LocalizedStringResource(stringLiteral: "")), value: (node.string(1) ?? "")))
}

@MainActor @inline(never)
private func view307(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(LabeledContent((node.string(0) ?? ""), content: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view308(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(LabeledContent((node.string(0) ?? ""), value: (node.string(1) ?? "")))
}

@MainActor @inline(never)
private func view311(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(LabeledContent(content: { ChildViews(nodes: node.views(0), tokens: tokens) }, label: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view312(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(LazyHGrid(rows: (node.values(0, tokens, valueArgument_GridItem).map(safeGridItems) ?? []), alignment: (valueArgument_VerticalAlignment(node.argumentValue(1), tokens) ?? .center), spacing: node.cgFloat(2), pinnedViews: (valueArgument_PinnedScrollableViews(node.argumentValue(3), tokens) ?? .init()), content: { ChildViews(nodes: node.views(4), tokens: tokens) }))
}

@MainActor @inline(never)
private func view313(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(LazyHStack(alignment: (valueArgument_VerticalAlignment(node.argumentValue(0), tokens) ?? .center), spacing: node.cgFloat(1), pinnedViews: (valueArgument_PinnedScrollableViews(node.argumentValue(2), tokens) ?? .init()), content: { ChildViews(nodes: node.views(3), tokens: tokens) }))
}

@MainActor @inline(never)
private func view314(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(LazyVGrid(columns: (node.values(0, tokens, valueArgument_GridItem).map(safeGridItems) ?? []), alignment: (valueArgument_HorizontalAlignment(node.argumentValue(1), tokens) ?? .center), spacing: node.cgFloat(2), pinnedViews: (valueArgument_PinnedScrollableViews(node.argumentValue(3), tokens) ?? .init()), content: { ChildViews(nodes: node.views(4), tokens: tokens) }))
}

@MainActor @inline(never)
private func view315(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(LazyVStack(alignment: (valueArgument_HorizontalAlignment(node.argumentValue(0), tokens) ?? .center), spacing: node.cgFloat(1), pinnedViews: (valueArgument_PinnedScrollableViews(node.argumentValue(2), tokens) ?? .init()), content: { ChildViews(nodes: node.views(3), tokens: tokens) }))
}

@MainActor @inline(never)
private func chart316(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch (node.plottableKind(0), node.plottableKind(1)) {
    case (.string, .string): return AnyChartContent(LineMark(x: node.plottable(0, as: String.self), y: node.plottable(1, as: String.self)))
    case (.string, .int): return AnyChartContent(LineMark(x: node.plottable(0, as: String.self), y: node.plottable(1, as: Int.self)))
    case (.string, .double): return AnyChartContent(LineMark(x: node.plottable(0, as: String.self), y: node.plottable(1, as: Double.self)))
    case (.string, .date): return AnyChartContent(LineMark(x: node.plottable(0, as: String.self), y: node.plottable(1, as: Date.self)))
    case (.int, .string): return AnyChartContent(LineMark(x: node.plottable(0, as: Int.self), y: node.plottable(1, as: String.self)))
    case (.int, .int): return AnyChartContent(LineMark(x: node.plottable(0, as: Int.self), y: node.plottable(1, as: Int.self)))
    case (.int, .double): return AnyChartContent(LineMark(x: node.plottable(0, as: Int.self), y: node.plottable(1, as: Double.self)))
    case (.int, .date): return AnyChartContent(LineMark(x: node.plottable(0, as: Int.self), y: node.plottable(1, as: Date.self)))
    case (.double, .string): return AnyChartContent(LineMark(x: node.plottable(0, as: Double.self), y: node.plottable(1, as: String.self)))
    case (.double, .int): return AnyChartContent(LineMark(x: node.plottable(0, as: Double.self), y: node.plottable(1, as: Int.self)))
    case (.double, .double): return AnyChartContent(LineMark(x: node.plottable(0, as: Double.self), y: node.plottable(1, as: Double.self)))
    case (.double, .date): return AnyChartContent(LineMark(x: node.plottable(0, as: Double.self), y: node.plottable(1, as: Date.self)))
    case (.date, .string): return AnyChartContent(LineMark(x: node.plottable(0, as: Date.self), y: node.plottable(1, as: String.self)))
    case (.date, .int): return AnyChartContent(LineMark(x: node.plottable(0, as: Date.self), y: node.plottable(1, as: Int.self)))
    case (.date, .double): return AnyChartContent(LineMark(x: node.plottable(0, as: Date.self), y: node.plottable(1, as: Double.self)))
    default: return AnyChartContent(LineMark(x: node.plottable(0, as: Date.self), y: node.plottable(1, as: Date.self)))
    }
}

@MainActor @inline(never)
private func chart317(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch (node.plottableKind(0), node.plottableKind(1), node.plottableKind(2)) {
    case (.string, .string, .string): return AnyChartContent(LineMark(x: node.plottable(0, as: String.self), y: node.plottable(1, as: String.self), series: node.plottable(2, as: String.self)))
    case (.string, .string, .int): return AnyChartContent(LineMark(x: node.plottable(0, as: String.self), y: node.plottable(1, as: String.self), series: node.plottable(2, as: Int.self)))
    case (.string, .string, .double): return AnyChartContent(LineMark(x: node.plottable(0, as: String.self), y: node.plottable(1, as: String.self), series: node.plottable(2, as: Double.self)))
    case (.string, .int, .string): return AnyChartContent(LineMark(x: node.plottable(0, as: String.self), y: node.plottable(1, as: Int.self), series: node.plottable(2, as: String.self)))
    case (.string, .int, .int): return AnyChartContent(LineMark(x: node.plottable(0, as: String.self), y: node.plottable(1, as: Int.self), series: node.plottable(2, as: Int.self)))
    case (.string, .int, .double): return AnyChartContent(LineMark(x: node.plottable(0, as: String.self), y: node.plottable(1, as: Int.self), series: node.plottable(2, as: Double.self)))
    case (.string, .double, .string): return AnyChartContent(LineMark(x: node.plottable(0, as: String.self), y: node.plottable(1, as: Double.self), series: node.plottable(2, as: String.self)))
    case (.string, .double, .int): return AnyChartContent(LineMark(x: node.plottable(0, as: String.self), y: node.plottable(1, as: Double.self), series: node.plottable(2, as: Int.self)))
    case (.string, .double, .double): return AnyChartContent(LineMark(x: node.plottable(0, as: String.self), y: node.plottable(1, as: Double.self), series: node.plottable(2, as: Double.self)))
    case (.string, .date, .string): return AnyChartContent(LineMark(x: node.plottable(0, as: String.self), y: node.plottable(1, as: Date.self), series: node.plottable(2, as: String.self)))
    case (.string, .date, .int): return AnyChartContent(LineMark(x: node.plottable(0, as: String.self), y: node.plottable(1, as: Date.self), series: node.plottable(2, as: Int.self)))
    case (.string, .date, .double): return AnyChartContent(LineMark(x: node.plottable(0, as: String.self), y: node.plottable(1, as: Date.self), series: node.plottable(2, as: Double.self)))
    case (.int, .string, .string): return AnyChartContent(LineMark(x: node.plottable(0, as: Int.self), y: node.plottable(1, as: String.self), series: node.plottable(2, as: String.self)))
    case (.int, .string, .int): return AnyChartContent(LineMark(x: node.plottable(0, as: Int.self), y: node.plottable(1, as: String.self), series: node.plottable(2, as: Int.self)))
    case (.int, .string, .double): return AnyChartContent(LineMark(x: node.plottable(0, as: Int.self), y: node.plottable(1, as: String.self), series: node.plottable(2, as: Double.self)))
    case (.int, .int, .string): return AnyChartContent(LineMark(x: node.plottable(0, as: Int.self), y: node.plottable(1, as: Int.self), series: node.plottable(2, as: String.self)))
    case (.int, .int, .int): return AnyChartContent(LineMark(x: node.plottable(0, as: Int.self), y: node.plottable(1, as: Int.self), series: node.plottable(2, as: Int.self)))
    case (.int, .int, .double): return AnyChartContent(LineMark(x: node.plottable(0, as: Int.self), y: node.plottable(1, as: Int.self), series: node.plottable(2, as: Double.self)))
    case (.int, .double, .string): return AnyChartContent(LineMark(x: node.plottable(0, as: Int.self), y: node.plottable(1, as: Double.self), series: node.plottable(2, as: String.self)))
    case (.int, .double, .int): return AnyChartContent(LineMark(x: node.plottable(0, as: Int.self), y: node.plottable(1, as: Double.self), series: node.plottable(2, as: Int.self)))
    case (.int, .double, .double): return AnyChartContent(LineMark(x: node.plottable(0, as: Int.self), y: node.plottable(1, as: Double.self), series: node.plottable(2, as: Double.self)))
    case (.int, .date, .string): return AnyChartContent(LineMark(x: node.plottable(0, as: Int.self), y: node.plottable(1, as: Date.self), series: node.plottable(2, as: String.self)))
    case (.int, .date, .int): return AnyChartContent(LineMark(x: node.plottable(0, as: Int.self), y: node.plottable(1, as: Date.self), series: node.plottable(2, as: Int.self)))
    case (.int, .date, .double): return AnyChartContent(LineMark(x: node.plottable(0, as: Int.self), y: node.plottable(1, as: Date.self), series: node.plottable(2, as: Double.self)))
    case (.double, .string, .string): return AnyChartContent(LineMark(x: node.plottable(0, as: Double.self), y: node.plottable(1, as: String.self), series: node.plottable(2, as: String.self)))
    case (.double, .string, .int): return AnyChartContent(LineMark(x: node.plottable(0, as: Double.self), y: node.plottable(1, as: String.self), series: node.plottable(2, as: Int.self)))
    case (.double, .string, .double): return AnyChartContent(LineMark(x: node.plottable(0, as: Double.self), y: node.plottable(1, as: String.self), series: node.plottable(2, as: Double.self)))
    case (.double, .int, .string): return AnyChartContent(LineMark(x: node.plottable(0, as: Double.self), y: node.plottable(1, as: Int.self), series: node.plottable(2, as: String.self)))
    case (.double, .int, .int): return AnyChartContent(LineMark(x: node.plottable(0, as: Double.self), y: node.plottable(1, as: Int.self), series: node.plottable(2, as: Int.self)))
    case (.double, .int, .double): return AnyChartContent(LineMark(x: node.plottable(0, as: Double.self), y: node.plottable(1, as: Int.self), series: node.plottable(2, as: Double.self)))
    case (.double, .double, .string): return AnyChartContent(LineMark(x: node.plottable(0, as: Double.self), y: node.plottable(1, as: Double.self), series: node.plottable(2, as: String.self)))
    case (.double, .double, .int): return AnyChartContent(LineMark(x: node.plottable(0, as: Double.self), y: node.plottable(1, as: Double.self), series: node.plottable(2, as: Int.self)))
    case (.double, .double, .double): return AnyChartContent(LineMark(x: node.plottable(0, as: Double.self), y: node.plottable(1, as: Double.self), series: node.plottable(2, as: Double.self)))
    case (.double, .date, .string): return AnyChartContent(LineMark(x: node.plottable(0, as: Double.self), y: node.plottable(1, as: Date.self), series: node.plottable(2, as: String.self)))
    case (.double, .date, .int): return AnyChartContent(LineMark(x: node.plottable(0, as: Double.self), y: node.plottable(1, as: Date.self), series: node.plottable(2, as: Int.self)))
    case (.double, .date, .double): return AnyChartContent(LineMark(x: node.plottable(0, as: Double.self), y: node.plottable(1, as: Date.self), series: node.plottable(2, as: Double.self)))
    case (.date, .string, .string): return AnyChartContent(LineMark(x: node.plottable(0, as: Date.self), y: node.plottable(1, as: String.self), series: node.plottable(2, as: String.self)))
    case (.date, .string, .int): return AnyChartContent(LineMark(x: node.plottable(0, as: Date.self), y: node.plottable(1, as: String.self), series: node.plottable(2, as: Int.self)))
    case (.date, .string, .double): return AnyChartContent(LineMark(x: node.plottable(0, as: Date.self), y: node.plottable(1, as: String.self), series: node.plottable(2, as: Double.self)))
    case (.date, .int, .string): return AnyChartContent(LineMark(x: node.plottable(0, as: Date.self), y: node.plottable(1, as: Int.self), series: node.plottable(2, as: String.self)))
    case (.date, .int, .int): return AnyChartContent(LineMark(x: node.plottable(0, as: Date.self), y: node.plottable(1, as: Int.self), series: node.plottable(2, as: Int.self)))
    case (.date, .int, .double): return AnyChartContent(LineMark(x: node.plottable(0, as: Date.self), y: node.plottable(1, as: Int.self), series: node.plottable(2, as: Double.self)))
    case (.date, .double, .string): return AnyChartContent(LineMark(x: node.plottable(0, as: Date.self), y: node.plottable(1, as: Double.self), series: node.plottable(2, as: String.self)))
    case (.date, .double, .int): return AnyChartContent(LineMark(x: node.plottable(0, as: Date.self), y: node.plottable(1, as: Double.self), series: node.plottable(2, as: Int.self)))
    case (.date, .double, .double): return AnyChartContent(LineMark(x: node.plottable(0, as: Date.self), y: node.plottable(1, as: Double.self), series: node.plottable(2, as: Double.self)))
    case (.date, .date, .string): return AnyChartContent(LineMark(x: node.plottable(0, as: Date.self), y: node.plottable(1, as: Date.self), series: node.plottable(2, as: String.self)))
    case (.date, .date, .int): return AnyChartContent(LineMark(x: node.plottable(0, as: Date.self), y: node.plottable(1, as: Date.self), series: node.plottable(2, as: Int.self)))
    default: return AnyChartContent(LineMark(x: node.plottable(0, as: Date.self), y: node.plottable(1, as: Date.self), series: node.plottable(2, as: Double.self)))
    }
}

@MainActor @inline(never)
private func view318(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(LinearGradient(colors: (node.values(0, tokens, valueArgument_Color) ?? []), startPoint: (valueArgument_UnitPoint(node.argumentValue(1), tokens) ?? value_UnitPoint(0, tokens)), endPoint: (valueArgument_UnitPoint(node.argumentValue(2), tokens) ?? value_UnitPoint(0, tokens))))
}

@MainActor @inline(never)
private func view319(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(LinearGradient(gradient: (valueArgument_Gradient(node.argumentValue(0), tokens) ?? Gradient(colors: [])), startPoint: (valueArgument_UnitPoint(node.argumentValue(1), tokens) ?? value_UnitPoint(0, tokens)), endPoint: (valueArgument_UnitPoint(node.argumentValue(2), tokens) ?? value_UnitPoint(0, tokens))))
}

@MainActor @inline(never)
private func value321(_ node: ViewNode, _ tokens: RenderContext) -> LinearGradient? {
    LinearGradient.linearGradient((valueArgument_Gradient(node.argumentValue(0), tokens) ?? Gradient(colors: [])), startPoint: (valueArgument_UnitPoint(node.argumentValue(1), tokens) ?? value_UnitPoint(0, tokens)), endPoint: (valueArgument_UnitPoint(node.argumentValue(2), tokens) ?? value_UnitPoint(0, tokens)))
}

@MainActor @inline(never)
private func value322(_ node: ViewNode, _ tokens: RenderContext) -> LinearGradient? {
    LinearGradient.linearGradient(colors: (node.values(0, tokens, valueArgument_Color) ?? []), startPoint: (valueArgument_UnitPoint(node.argumentValue(1), tokens) ?? value_UnitPoint(0, tokens)), endPoint: (valueArgument_UnitPoint(node.argumentValue(2), tokens) ?? value_UnitPoint(0, tokens)))
}

@MainActor @inline(never)
private func view353(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(List(content: { ChildViews(nodes: node.views(0), tokens: tokens) }))
}

@MainActor @inline(never)
private func value356(_ node: ViewNode, _ tokens: RenderContext) -> MarkDimension? {
    MarkDimension.fixed((node.cgFloat(0) ?? 0))
}

@MainActor @inline(never)
private func value357(_ node: ViewNode, _ tokens: RenderContext) -> MarkDimension? {
    MarkDimension(floatLiteral: (node.double(0) ?? 0))
}

@MainActor @inline(never)
private func value358(_ node: ViewNode, _ tokens: RenderContext) -> MarkDimension? {
    MarkDimension(integerLiteral: (node.int(0) ?? 0))
}

@MainActor @inline(never)
private func value359(_ node: ViewNode, _ tokens: RenderContext) -> MarkDimension? {
    MarkDimension.inset((node.cgFloat(0) ?? 0))
}

@MainActor @inline(never)
private func value360(_ node: ViewNode, _ tokens: RenderContext) -> MarkDimension? {
    MarkDimension.ratio((node.cgFloat(0) ?? 0))
}

@MainActor @inline(never)
private func view361(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Menu(content: { ChildViews(nodes: node.views(1), tokens: tokens) }, label: { isolatedText(node.key(0, tokens) ?? LocalizedStringKey("")) }))
}

@MainActor @inline(never)
private func view365(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Menu(content: { ChildViews(nodes: node.views(2), tokens: tokens) }, label: { Label(title: { isolatedText(node.key(0, tokens) ?? LocalizedStringKey("")) }, icon: { Image(systemName: (node.string(1) ?? "")) }) }))
}

@MainActor @inline(never)
private func view367(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Menu((node.resource(0) ?? LocalizedStringResource(stringLiteral: "")), content: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view371(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Menu((node.resource(0) ?? LocalizedStringResource(stringLiteral: "")), systemImage: (node.string(1) ?? ""), content: { ChildViews(nodes: node.views(2), tokens: tokens) }))
}

@MainActor @inline(never)
private func view373(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Menu((node.string(0) ?? ""), content: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view376(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Menu((node.string(0) ?? ""), systemImage: (node.string(1) ?? ""), content: { ChildViews(nodes: node.views(2), tokens: tokens) }))
}

@MainActor @inline(never)
private func view378(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Menu(content: { ChildViews(nodes: node.views(0), tokens: tokens) }, label: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

#if os(macOS)
@MainActor @inline(never)
private func view380(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(MenuButton(label: isolatedText(node.key(0, tokens) ?? LocalizedStringKey("")), content: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}
#endif

#if os(macOS)
@MainActor @inline(never)
private func view381(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(MenuButton((node.string(0) ?? ""), content: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}
#endif

@MainActor @inline(never)
private func view383(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Path())
}

@MainActor @inline(never)
private func chart389(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch (node.plottableKind(1)) {
    case (.string): return AnyChartContent(PointMark(x: node.cgFloat(0), y: node.plottable(1, as: String.self)))
    case (.int): return AnyChartContent(PointMark(x: node.cgFloat(0), y: node.plottable(1, as: Int.self)))
    case (.double): return AnyChartContent(PointMark(x: node.cgFloat(0), y: node.plottable(1, as: Double.self)))
    default: return AnyChartContent(PointMark(x: node.cgFloat(0), y: node.plottable(1, as: Date.self)))
    }
}

@MainActor @inline(never)
private func chart390(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch (node.plottableKind(0)) {
    case (.string): return AnyChartContent(PointMark(x: node.plottable(0, as: String.self), y: node.plottable(1, as: String.self), z: node.plottable(2, as: String.self)))
    case (.int): return AnyChartContent(PointMark(x: node.plottable(0, as: Int.self), y: node.plottable(1, as: Int.self), z: node.plottable(2, as: Int.self)))
    default: return AnyChartContent(PointMark(x: node.plottable(0, as: Double.self), y: node.plottable(1, as: Double.self), z: node.plottable(2, as: Double.self)))
    }
}

@MainActor @inline(never)
private func chart391(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch (node.plottableKind(0)) {
    case (.string): return AnyChartContent(PointMark(x: node.plottable(0, as: String.self), y: node.cgFloat(1)))
    case (.int): return AnyChartContent(PointMark(x: node.plottable(0, as: Int.self), y: node.cgFloat(1)))
    case (.double): return AnyChartContent(PointMark(x: node.plottable(0, as: Double.self), y: node.cgFloat(1)))
    default: return AnyChartContent(PointMark(x: node.plottable(0, as: Date.self), y: node.cgFloat(1)))
    }
}

@MainActor @inline(never)
private func chart392(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch (node.plottableKind(0), node.plottableKind(1)) {
    case (.string, .string): return AnyChartContent(PointMark(x: node.plottable(0, as: String.self), y: node.plottable(1, as: String.self)))
    case (.string, .int): return AnyChartContent(PointMark(x: node.plottable(0, as: String.self), y: node.plottable(1, as: Int.self)))
    case (.string, .double): return AnyChartContent(PointMark(x: node.plottable(0, as: String.self), y: node.plottable(1, as: Double.self)))
    case (.string, .date): return AnyChartContent(PointMark(x: node.plottable(0, as: String.self), y: node.plottable(1, as: Date.self)))
    case (.int, .string): return AnyChartContent(PointMark(x: node.plottable(0, as: Int.self), y: node.plottable(1, as: String.self)))
    case (.int, .int): return AnyChartContent(PointMark(x: node.plottable(0, as: Int.self), y: node.plottable(1, as: Int.self)))
    case (.int, .double): return AnyChartContent(PointMark(x: node.plottable(0, as: Int.self), y: node.plottable(1, as: Double.self)))
    case (.int, .date): return AnyChartContent(PointMark(x: node.plottable(0, as: Int.self), y: node.plottable(1, as: Date.self)))
    case (.double, .string): return AnyChartContent(PointMark(x: node.plottable(0, as: Double.self), y: node.plottable(1, as: String.self)))
    case (.double, .int): return AnyChartContent(PointMark(x: node.plottable(0, as: Double.self), y: node.plottable(1, as: Int.self)))
    case (.double, .double): return AnyChartContent(PointMark(x: node.plottable(0, as: Double.self), y: node.plottable(1, as: Double.self)))
    case (.double, .date): return AnyChartContent(PointMark(x: node.plottable(0, as: Double.self), y: node.plottable(1, as: Date.self)))
    case (.date, .string): return AnyChartContent(PointMark(x: node.plottable(0, as: Date.self), y: node.plottable(1, as: String.self)))
    case (.date, .int): return AnyChartContent(PointMark(x: node.plottable(0, as: Date.self), y: node.plottable(1, as: Int.self)))
    case (.date, .double): return AnyChartContent(PointMark(x: node.plottable(0, as: Date.self), y: node.plottable(1, as: Double.self)))
    default: return AnyChartContent(PointMark(x: node.plottable(0, as: Date.self), y: node.plottable(1, as: Date.self)))
    }
}

@MainActor @inline(never)
private func view393(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(ProgressView())
}

@MainActor @inline(never)
private func view394(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(ProgressView(label: { isolatedText(node.key(0, tokens) ?? LocalizedStringKey("")) }))
}

@MainActor @inline(never)
private func view395(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(ProgressView(value: node.double(1), total: (node.double(2) ?? 1.0), label: { isolatedText(node.key(0, tokens) ?? LocalizedStringKey("")) }))
}

@MainActor @inline(never)
private func view396(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(ProgressView((node.resource(0) ?? LocalizedStringResource(stringLiteral: ""))))
}

@MainActor @inline(never)
private func view397(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(ProgressView((node.resource(0) ?? LocalizedStringResource(stringLiteral: "")), value: node.double(1), total: (node.double(2) ?? 1.0)))
}

@MainActor @inline(never)
private func view398(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(ProgressView((node.string(0) ?? "")))
}

@MainActor @inline(never)
private func view399(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(ProgressView((node.string(0) ?? ""), value: node.double(1), total: (node.double(2) ?? 1.0)))
}

@MainActor @inline(never)
private func view401(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(ProgressView(label: { ChildViews(nodes: node.views(0), tokens: tokens) }))
}

@MainActor @inline(never)
private func view405(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(ProgressView(value: node.double(0), total: (node.double(1) ?? 1.0)))
}

@MainActor @inline(never)
private func view406(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(ProgressView(value: node.double(0), total: (node.double(1) ?? 1.0), label: { ChildViews(nodes: node.views(2), tokens: tokens) }))
}

@MainActor @inline(never)
private func view407(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(ProgressView(value: node.double(0), total: (node.double(1) ?? 1.0), label: { ChildViews(nodes: node.views(2), tokens: tokens) }, currentValueLabel: { ChildViews(nodes: node.views(3), tokens: tokens) }))
}

@MainActor @inline(never)
private func view408(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(RadialGradient(colors: (node.values(0, tokens, valueArgument_Color) ?? []), center: (valueArgument_UnitPoint(node.argumentValue(1), tokens) ?? value_UnitPoint(0, tokens)), startRadius: (node.cgFloat(2) ?? 0), endRadius: (node.cgFloat(3) ?? 0)))
}

@MainActor @inline(never)
private func view409(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(RadialGradient(gradient: (valueArgument_Gradient(node.argumentValue(0), tokens) ?? Gradient(colors: [])), center: (valueArgument_UnitPoint(node.argumentValue(1), tokens) ?? value_UnitPoint(0, tokens)), startRadius: (node.cgFloat(2) ?? 0), endRadius: (node.cgFloat(3) ?? 0)))
}

@MainActor @inline(never)
private func value411(_ node: ViewNode, _ tokens: RenderContext) -> RadialGradient? {
    RadialGradient.radialGradient((valueArgument_Gradient(node.argumentValue(0), tokens) ?? Gradient(colors: [])), center: (valueArgument_UnitPoint(node.argumentValue(1), tokens) ?? value_UnitPoint(0, tokens)), startRadius: (node.cgFloat(2) ?? 0), endRadius: (node.cgFloat(3) ?? 0))
}

@MainActor @inline(never)
private func value412(_ node: ViewNode, _ tokens: RenderContext) -> RadialGradient? {
    RadialGradient.radialGradient(colors: (node.values(0, tokens, valueArgument_Color) ?? []), center: (valueArgument_UnitPoint(node.argumentValue(1), tokens) ?? value_UnitPoint(0, tokens)), startRadius: (node.cgFloat(2) ?? 0), endRadius: (node.cgFloat(3) ?? 0))
}

@MainActor @inline(never)
private func view414(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Rectangle())
}

@MainActor @inline(never)
private func view415(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Rectangle.rect)
}

@MainActor @inline(never)
private func chart416(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch (node.plottableKind(0)) {
    case (.string): return AnyChartContent(RectangleMark(x: node.plottable(0, as: String.self), y: node.plottable(1, as: String.self), z: node.plottable(2, as: String.self)))
    case (.int): return AnyChartContent(RectangleMark(x: node.plottable(0, as: Int.self), y: node.plottable(1, as: Int.self), z: node.plottable(2, as: Int.self)))
    default: return AnyChartContent(RectangleMark(x: node.plottable(0, as: Double.self), y: node.plottable(1, as: Double.self), z: node.plottable(2, as: Double.self)))
    }
}

@MainActor @inline(never)
private func chart417(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch (node.plottableKind(0), node.plottableKind(1)) {
    case (.string, .string): return AnyChartContent(RectangleMark(x: node.plottable(0, as: String.self), y: node.plottable(1, as: String.self), width: (valueArgument_MarkDimension(node.argumentValue(2), tokens) ?? .automatic), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    case (.string, .int): return AnyChartContent(RectangleMark(x: node.plottable(0, as: String.self), y: node.plottable(1, as: Int.self), width: (valueArgument_MarkDimension(node.argumentValue(2), tokens) ?? .automatic), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    case (.string, .double): return AnyChartContent(RectangleMark(x: node.plottable(0, as: String.self), y: node.plottable(1, as: Double.self), width: (valueArgument_MarkDimension(node.argumentValue(2), tokens) ?? .automatic), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    case (.string, .date): return AnyChartContent(RectangleMark(x: node.plottable(0, as: String.self), y: node.plottable(1, as: Date.self), width: (valueArgument_MarkDimension(node.argumentValue(2), tokens) ?? .automatic), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    case (.int, .string): return AnyChartContent(RectangleMark(x: node.plottable(0, as: Int.self), y: node.plottable(1, as: String.self), width: (valueArgument_MarkDimension(node.argumentValue(2), tokens) ?? .automatic), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    case (.int, .int): return AnyChartContent(RectangleMark(x: node.plottable(0, as: Int.self), y: node.plottable(1, as: Int.self), width: (valueArgument_MarkDimension(node.argumentValue(2), tokens) ?? .automatic), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    case (.int, .double): return AnyChartContent(RectangleMark(x: node.plottable(0, as: Int.self), y: node.plottable(1, as: Double.self), width: (valueArgument_MarkDimension(node.argumentValue(2), tokens) ?? .automatic), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    case (.int, .date): return AnyChartContent(RectangleMark(x: node.plottable(0, as: Int.self), y: node.plottable(1, as: Date.self), width: (valueArgument_MarkDimension(node.argumentValue(2), tokens) ?? .automatic), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    case (.double, .string): return AnyChartContent(RectangleMark(x: node.plottable(0, as: Double.self), y: node.plottable(1, as: String.self), width: (valueArgument_MarkDimension(node.argumentValue(2), tokens) ?? .automatic), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    case (.double, .int): return AnyChartContent(RectangleMark(x: node.plottable(0, as: Double.self), y: node.plottable(1, as: Int.self), width: (valueArgument_MarkDimension(node.argumentValue(2), tokens) ?? .automatic), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    case (.double, .double): return AnyChartContent(RectangleMark(x: node.plottable(0, as: Double.self), y: node.plottable(1, as: Double.self), width: (valueArgument_MarkDimension(node.argumentValue(2), tokens) ?? .automatic), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    case (.double, .date): return AnyChartContent(RectangleMark(x: node.plottable(0, as: Double.self), y: node.plottable(1, as: Date.self), width: (valueArgument_MarkDimension(node.argumentValue(2), tokens) ?? .automatic), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    case (.date, .string): return AnyChartContent(RectangleMark(x: node.plottable(0, as: Date.self), y: node.plottable(1, as: String.self), width: (valueArgument_MarkDimension(node.argumentValue(2), tokens) ?? .automatic), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    case (.date, .int): return AnyChartContent(RectangleMark(x: node.plottable(0, as: Date.self), y: node.plottable(1, as: Int.self), width: (valueArgument_MarkDimension(node.argumentValue(2), tokens) ?? .automatic), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    case (.date, .double): return AnyChartContent(RectangleMark(x: node.plottable(0, as: Date.self), y: node.plottable(1, as: Double.self), width: (valueArgument_MarkDimension(node.argumentValue(2), tokens) ?? .automatic), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    default: return AnyChartContent(RectangleMark(x: node.plottable(0, as: Date.self), y: node.plottable(1, as: Date.self), width: (valueArgument_MarkDimension(node.argumentValue(2), tokens) ?? .automatic), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    }
}

@MainActor @inline(never)
private func chart418(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch (node.plottableKind(0)) {
    case (.string): return AnyChartContent(RectangleMark(x: node.plottable(0, as: String.self), yStart: node.cgFloat(1), yEnd: node.cgFloat(2), width: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    case (.int): return AnyChartContent(RectangleMark(x: node.plottable(0, as: Int.self), yStart: node.cgFloat(1), yEnd: node.cgFloat(2), width: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    case (.double): return AnyChartContent(RectangleMark(x: node.plottable(0, as: Double.self), yStart: node.cgFloat(1), yEnd: node.cgFloat(2), width: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    default: return AnyChartContent(RectangleMark(x: node.plottable(0, as: Date.self), yStart: node.cgFloat(1), yEnd: node.cgFloat(2), width: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    }
}

@MainActor @inline(never)
private func chart419(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch (node.plottableKind(0), node.plottableKind(1)) {
    case (.string, .string): return AnyChartContent(RectangleMark(x: node.plottable(0, as: String.self), yStart: node.plottable(1, as: String.self), yEnd: node.plottable(2, as: String.self), width: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    case (.string, .int): return AnyChartContent(RectangleMark(x: node.plottable(0, as: String.self), yStart: node.plottable(1, as: Int.self), yEnd: node.plottable(2, as: Int.self), width: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    case (.string, .double): return AnyChartContent(RectangleMark(x: node.plottable(0, as: String.self), yStart: node.plottable(1, as: Double.self), yEnd: node.plottable(2, as: Double.self), width: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    case (.string, .date): return AnyChartContent(RectangleMark(x: node.plottable(0, as: String.self), yStart: node.plottable(1, as: Date.self), yEnd: node.plottable(2, as: Date.self), width: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    case (.int, .string): return AnyChartContent(RectangleMark(x: node.plottable(0, as: Int.self), yStart: node.plottable(1, as: String.self), yEnd: node.plottable(2, as: String.self), width: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    case (.int, .int): return AnyChartContent(RectangleMark(x: node.plottable(0, as: Int.self), yStart: node.plottable(1, as: Int.self), yEnd: node.plottable(2, as: Int.self), width: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    case (.int, .double): return AnyChartContent(RectangleMark(x: node.plottable(0, as: Int.self), yStart: node.plottable(1, as: Double.self), yEnd: node.plottable(2, as: Double.self), width: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    case (.int, .date): return AnyChartContent(RectangleMark(x: node.plottable(0, as: Int.self), yStart: node.plottable(1, as: Date.self), yEnd: node.plottable(2, as: Date.self), width: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    case (.double, .string): return AnyChartContent(RectangleMark(x: node.plottable(0, as: Double.self), yStart: node.plottable(1, as: String.self), yEnd: node.plottable(2, as: String.self), width: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    case (.double, .int): return AnyChartContent(RectangleMark(x: node.plottable(0, as: Double.self), yStart: node.plottable(1, as: Int.self), yEnd: node.plottable(2, as: Int.self), width: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    case (.double, .double): return AnyChartContent(RectangleMark(x: node.plottable(0, as: Double.self), yStart: node.plottable(1, as: Double.self), yEnd: node.plottable(2, as: Double.self), width: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    case (.double, .date): return AnyChartContent(RectangleMark(x: node.plottable(0, as: Double.self), yStart: node.plottable(1, as: Date.self), yEnd: node.plottable(2, as: Date.self), width: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    case (.date, .string): return AnyChartContent(RectangleMark(x: node.plottable(0, as: Date.self), yStart: node.plottable(1, as: String.self), yEnd: node.plottable(2, as: String.self), width: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    case (.date, .int): return AnyChartContent(RectangleMark(x: node.plottable(0, as: Date.self), yStart: node.plottable(1, as: Int.self), yEnd: node.plottable(2, as: Int.self), width: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    case (.date, .double): return AnyChartContent(RectangleMark(x: node.plottable(0, as: Date.self), yStart: node.plottable(1, as: Double.self), yEnd: node.plottable(2, as: Double.self), width: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    default: return AnyChartContent(RectangleMark(x: node.plottable(0, as: Date.self), yStart: node.plottable(1, as: Date.self), yEnd: node.plottable(2, as: Date.self), width: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    }
}

@MainActor @inline(never)
private func chart420(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch (node.plottableKind(2)) {
    case (.string): return AnyChartContent(RectangleMark(xStart: node.cgFloat(0), xEnd: node.cgFloat(1), y: node.plottable(2, as: String.self), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    case (.int): return AnyChartContent(RectangleMark(xStart: node.cgFloat(0), xEnd: node.cgFloat(1), y: node.plottable(2, as: Int.self), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    case (.double): return AnyChartContent(RectangleMark(xStart: node.cgFloat(0), xEnd: node.cgFloat(1), y: node.plottable(2, as: Double.self), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    default: return AnyChartContent(RectangleMark(xStart: node.cgFloat(0), xEnd: node.cgFloat(1), y: node.plottable(2, as: Date.self), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    }
}

@MainActor @inline(never)
private func chart421(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    AnyChartContent(RectangleMark(xStart: node.cgFloat(0), xEnd: node.cgFloat(1), yStart: node.cgFloat(2), yEnd: node.cgFloat(3)))
}

@MainActor @inline(never)
private func chart422(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch (node.plottableKind(2)) {
    case (.string): return AnyChartContent(RectangleMark(xStart: node.cgFloat(0), xEnd: node.cgFloat(1), yStart: node.plottable(2, as: String.self), yEnd: node.plottable(3, as: String.self)))
    case (.int): return AnyChartContent(RectangleMark(xStart: node.cgFloat(0), xEnd: node.cgFloat(1), yStart: node.plottable(2, as: Int.self), yEnd: node.plottable(3, as: Int.self)))
    case (.double): return AnyChartContent(RectangleMark(xStart: node.cgFloat(0), xEnd: node.cgFloat(1), yStart: node.plottable(2, as: Double.self), yEnd: node.plottable(3, as: Double.self)))
    default: return AnyChartContent(RectangleMark(xStart: node.cgFloat(0), xEnd: node.cgFloat(1), yStart: node.plottable(2, as: Date.self), yEnd: node.plottable(3, as: Date.self)))
    }
}

@MainActor @inline(never)
private func chart423(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch (node.plottableKind(0), node.plottableKind(2)) {
    case (.string, .string): return AnyChartContent(RectangleMark(xStart: node.plottable(0, as: String.self), xEnd: node.plottable(1, as: String.self), y: node.plottable(2, as: String.self), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    case (.string, .int): return AnyChartContent(RectangleMark(xStart: node.plottable(0, as: String.self), xEnd: node.plottable(1, as: String.self), y: node.plottable(2, as: Int.self), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    case (.string, .double): return AnyChartContent(RectangleMark(xStart: node.plottable(0, as: String.self), xEnd: node.plottable(1, as: String.self), y: node.plottable(2, as: Double.self), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    case (.string, .date): return AnyChartContent(RectangleMark(xStart: node.plottable(0, as: String.self), xEnd: node.plottable(1, as: String.self), y: node.plottable(2, as: Date.self), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    case (.int, .string): return AnyChartContent(RectangleMark(xStart: node.plottable(0, as: Int.self), xEnd: node.plottable(1, as: Int.self), y: node.plottable(2, as: String.self), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    case (.int, .int): return AnyChartContent(RectangleMark(xStart: node.plottable(0, as: Int.self), xEnd: node.plottable(1, as: Int.self), y: node.plottable(2, as: Int.self), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    case (.int, .double): return AnyChartContent(RectangleMark(xStart: node.plottable(0, as: Int.self), xEnd: node.plottable(1, as: Int.self), y: node.plottable(2, as: Double.self), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    case (.int, .date): return AnyChartContent(RectangleMark(xStart: node.plottable(0, as: Int.self), xEnd: node.plottable(1, as: Int.self), y: node.plottable(2, as: Date.self), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    case (.double, .string): return AnyChartContent(RectangleMark(xStart: node.plottable(0, as: Double.self), xEnd: node.plottable(1, as: Double.self), y: node.plottable(2, as: String.self), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    case (.double, .int): return AnyChartContent(RectangleMark(xStart: node.plottable(0, as: Double.self), xEnd: node.plottable(1, as: Double.self), y: node.plottable(2, as: Int.self), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    case (.double, .double): return AnyChartContent(RectangleMark(xStart: node.plottable(0, as: Double.self), xEnd: node.plottable(1, as: Double.self), y: node.plottable(2, as: Double.self), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    case (.double, .date): return AnyChartContent(RectangleMark(xStart: node.plottable(0, as: Double.self), xEnd: node.plottable(1, as: Double.self), y: node.plottable(2, as: Date.self), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    case (.date, .string): return AnyChartContent(RectangleMark(xStart: node.plottable(0, as: Date.self), xEnd: node.plottable(1, as: Date.self), y: node.plottable(2, as: String.self), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    case (.date, .int): return AnyChartContent(RectangleMark(xStart: node.plottable(0, as: Date.self), xEnd: node.plottable(1, as: Date.self), y: node.plottable(2, as: Int.self), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    case (.date, .double): return AnyChartContent(RectangleMark(xStart: node.plottable(0, as: Date.self), xEnd: node.plottable(1, as: Date.self), y: node.plottable(2, as: Double.self), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    default: return AnyChartContent(RectangleMark(xStart: node.plottable(0, as: Date.self), xEnd: node.plottable(1, as: Date.self), y: node.plottable(2, as: Date.self), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    }
}

@MainActor @inline(never)
private func chart424(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch (node.plottableKind(0)) {
    case (.string): return AnyChartContent(RectangleMark(xStart: node.plottable(0, as: String.self), xEnd: node.plottable(1, as: String.self), yStart: node.cgFloat(2), yEnd: node.cgFloat(3)))
    case (.int): return AnyChartContent(RectangleMark(xStart: node.plottable(0, as: Int.self), xEnd: node.plottable(1, as: Int.self), yStart: node.cgFloat(2), yEnd: node.cgFloat(3)))
    case (.double): return AnyChartContent(RectangleMark(xStart: node.plottable(0, as: Double.self), xEnd: node.plottable(1, as: Double.self), yStart: node.cgFloat(2), yEnd: node.cgFloat(3)))
    default: return AnyChartContent(RectangleMark(xStart: node.plottable(0, as: Date.self), xEnd: node.plottable(1, as: Date.self), yStart: node.cgFloat(2), yEnd: node.cgFloat(3)))
    }
}

@MainActor @inline(never)
private func chart425(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch (node.plottableKind(0), node.plottableKind(2)) {
    case (.string, .string): return AnyChartContent(RectangleMark(xStart: node.plottable(0, as: String.self), xEnd: node.plottable(1, as: String.self), yStart: node.plottable(2, as: String.self), yEnd: node.plottable(3, as: String.self)))
    case (.string, .int): return AnyChartContent(RectangleMark(xStart: node.plottable(0, as: String.self), xEnd: node.plottable(1, as: String.self), yStart: node.plottable(2, as: Int.self), yEnd: node.plottable(3, as: Int.self)))
    case (.string, .double): return AnyChartContent(RectangleMark(xStart: node.plottable(0, as: String.self), xEnd: node.plottable(1, as: String.self), yStart: node.plottable(2, as: Double.self), yEnd: node.plottable(3, as: Double.self)))
    case (.string, .date): return AnyChartContent(RectangleMark(xStart: node.plottable(0, as: String.self), xEnd: node.plottable(1, as: String.self), yStart: node.plottable(2, as: Date.self), yEnd: node.plottable(3, as: Date.self)))
    case (.int, .string): return AnyChartContent(RectangleMark(xStart: node.plottable(0, as: Int.self), xEnd: node.plottable(1, as: Int.self), yStart: node.plottable(2, as: String.self), yEnd: node.plottable(3, as: String.self)))
    case (.int, .int): return AnyChartContent(RectangleMark(xStart: node.plottable(0, as: Int.self), xEnd: node.plottable(1, as: Int.self), yStart: node.plottable(2, as: Int.self), yEnd: node.plottable(3, as: Int.self)))
    case (.int, .double): return AnyChartContent(RectangleMark(xStart: node.plottable(0, as: Int.self), xEnd: node.plottable(1, as: Int.self), yStart: node.plottable(2, as: Double.self), yEnd: node.plottable(3, as: Double.self)))
    case (.int, .date): return AnyChartContent(RectangleMark(xStart: node.plottable(0, as: Int.self), xEnd: node.plottable(1, as: Int.self), yStart: node.plottable(2, as: Date.self), yEnd: node.plottable(3, as: Date.self)))
    case (.double, .string): return AnyChartContent(RectangleMark(xStart: node.plottable(0, as: Double.self), xEnd: node.plottable(1, as: Double.self), yStart: node.plottable(2, as: String.self), yEnd: node.plottable(3, as: String.self)))
    case (.double, .int): return AnyChartContent(RectangleMark(xStart: node.plottable(0, as: Double.self), xEnd: node.plottable(1, as: Double.self), yStart: node.plottable(2, as: Int.self), yEnd: node.plottable(3, as: Int.self)))
    case (.double, .double): return AnyChartContent(RectangleMark(xStart: node.plottable(0, as: Double.self), xEnd: node.plottable(1, as: Double.self), yStart: node.plottable(2, as: Double.self), yEnd: node.plottable(3, as: Double.self)))
    case (.double, .date): return AnyChartContent(RectangleMark(xStart: node.plottable(0, as: Double.self), xEnd: node.plottable(1, as: Double.self), yStart: node.plottable(2, as: Date.self), yEnd: node.plottable(3, as: Date.self)))
    case (.date, .string): return AnyChartContent(RectangleMark(xStart: node.plottable(0, as: Date.self), xEnd: node.plottable(1, as: Date.self), yStart: node.plottable(2, as: String.self), yEnd: node.plottable(3, as: String.self)))
    case (.date, .int): return AnyChartContent(RectangleMark(xStart: node.plottable(0, as: Date.self), xEnd: node.plottable(1, as: Date.self), yStart: node.plottable(2, as: Int.self), yEnd: node.plottable(3, as: Int.self)))
    case (.date, .double): return AnyChartContent(RectangleMark(xStart: node.plottable(0, as: Date.self), xEnd: node.plottable(1, as: Date.self), yStart: node.plottable(2, as: Double.self), yEnd: node.plottable(3, as: Double.self)))
    default: return AnyChartContent(RectangleMark(xStart: node.plottable(0, as: Date.self), xEnd: node.plottable(1, as: Date.self), yStart: node.plottable(2, as: Date.self), yEnd: node.plottable(3, as: Date.self)))
    }
}

@MainActor @inline(never)
private func view426(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(RoundedRectangle(cornerRadius: (node.cgFloat(0) ?? 0), style: (valueArgument_RoundedCornerStyle(node.argumentValue(1), tokens) ?? .continuous)))
}

@MainActor @inline(never)
private func view428(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(RoundedRectangle.rect(cornerRadius: (node.cgFloat(0) ?? 0), style: (valueArgument_RoundedCornerStyle(node.argumentValue(1), tokens) ?? .continuous)))
}

@MainActor @inline(never)
private func chart430(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch (node.plottableKind(1)) {
    case (.string): return AnyChartContent(RuleMark(x: node.cgFloat(0), yStart: node.plottable(1, as: String.self), yEnd: node.plottable(2, as: String.self)))
    case (.int): return AnyChartContent(RuleMark(x: node.cgFloat(0), yStart: node.plottable(1, as: Int.self), yEnd: node.plottable(2, as: Int.self)))
    case (.double): return AnyChartContent(RuleMark(x: node.cgFloat(0), yStart: node.plottable(1, as: Double.self), yEnd: node.plottable(2, as: Double.self)))
    default: return AnyChartContent(RuleMark(x: node.cgFloat(0), yStart: node.plottable(1, as: Date.self), yEnd: node.plottable(2, as: Date.self)))
    }
}

@MainActor @inline(never)
private func chart431(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch (node.plottableKind(0)) {
    case (.string): return AnyChartContent(RuleMark(x: node.plottable(0, as: String.self), y: node.plottable(1, as: String.self), z: node.plottable(2, as: String.self)))
    case (.int): return AnyChartContent(RuleMark(x: node.plottable(0, as: Int.self), y: node.plottable(1, as: Int.self), z: node.plottable(2, as: Int.self)))
    default: return AnyChartContent(RuleMark(x: node.plottable(0, as: Double.self), y: node.plottable(1, as: Double.self), z: node.plottable(2, as: Double.self)))
    }
}

@MainActor @inline(never)
private func chart432(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch (node.plottableKind(0)) {
    case (.string): return AnyChartContent(RuleMark(x: node.plottable(0, as: String.self), yStart: node.cgFloat(1), yEnd: node.cgFloat(2)))
    case (.int): return AnyChartContent(RuleMark(x: node.plottable(0, as: Int.self), yStart: node.cgFloat(1), yEnd: node.cgFloat(2)))
    case (.double): return AnyChartContent(RuleMark(x: node.plottable(0, as: Double.self), yStart: node.cgFloat(1), yEnd: node.cgFloat(2)))
    default: return AnyChartContent(RuleMark(x: node.plottable(0, as: Date.self), yStart: node.cgFloat(1), yEnd: node.cgFloat(2)))
    }
}

@MainActor @inline(never)
private func chart433(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch (node.plottableKind(0), node.plottableKind(1)) {
    case (.string, .string): return AnyChartContent(RuleMark(x: node.plottable(0, as: String.self), yStart: node.plottable(1, as: String.self), yEnd: node.plottable(2, as: String.self)))
    case (.string, .int): return AnyChartContent(RuleMark(x: node.plottable(0, as: String.self), yStart: node.plottable(1, as: Int.self), yEnd: node.plottable(2, as: Int.self)))
    case (.string, .double): return AnyChartContent(RuleMark(x: node.plottable(0, as: String.self), yStart: node.plottable(1, as: Double.self), yEnd: node.plottable(2, as: Double.self)))
    case (.string, .date): return AnyChartContent(RuleMark(x: node.plottable(0, as: String.self), yStart: node.plottable(1, as: Date.self), yEnd: node.plottable(2, as: Date.self)))
    case (.int, .string): return AnyChartContent(RuleMark(x: node.plottable(0, as: Int.self), yStart: node.plottable(1, as: String.self), yEnd: node.plottable(2, as: String.self)))
    case (.int, .int): return AnyChartContent(RuleMark(x: node.plottable(0, as: Int.self), yStart: node.plottable(1, as: Int.self), yEnd: node.plottable(2, as: Int.self)))
    case (.int, .double): return AnyChartContent(RuleMark(x: node.plottable(0, as: Int.self), yStart: node.plottable(1, as: Double.self), yEnd: node.plottable(2, as: Double.self)))
    case (.int, .date): return AnyChartContent(RuleMark(x: node.plottable(0, as: Int.self), yStart: node.plottable(1, as: Date.self), yEnd: node.plottable(2, as: Date.self)))
    case (.double, .string): return AnyChartContent(RuleMark(x: node.plottable(0, as: Double.self), yStart: node.plottable(1, as: String.self), yEnd: node.plottable(2, as: String.self)))
    case (.double, .int): return AnyChartContent(RuleMark(x: node.plottable(0, as: Double.self), yStart: node.plottable(1, as: Int.self), yEnd: node.plottable(2, as: Int.self)))
    case (.double, .double): return AnyChartContent(RuleMark(x: node.plottable(0, as: Double.self), yStart: node.plottable(1, as: Double.self), yEnd: node.plottable(2, as: Double.self)))
    case (.double, .date): return AnyChartContent(RuleMark(x: node.plottable(0, as: Double.self), yStart: node.plottable(1, as: Date.self), yEnd: node.plottable(2, as: Date.self)))
    case (.date, .string): return AnyChartContent(RuleMark(x: node.plottable(0, as: Date.self), yStart: node.plottable(1, as: String.self), yEnd: node.plottable(2, as: String.self)))
    case (.date, .int): return AnyChartContent(RuleMark(x: node.plottable(0, as: Date.self), yStart: node.plottable(1, as: Int.self), yEnd: node.plottable(2, as: Int.self)))
    case (.date, .double): return AnyChartContent(RuleMark(x: node.plottable(0, as: Date.self), yStart: node.plottable(1, as: Double.self), yEnd: node.plottable(2, as: Double.self)))
    default: return AnyChartContent(RuleMark(x: node.plottable(0, as: Date.self), yStart: node.plottable(1, as: Date.self), yEnd: node.plottable(2, as: Date.self)))
    }
}

@MainActor @inline(never)
private func chart434(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch (node.plottableKind(2)) {
    case (.string): return AnyChartContent(RuleMark(xStart: node.cgFloat(0), xEnd: node.cgFloat(1), y: node.plottable(2, as: String.self)))
    case (.int): return AnyChartContent(RuleMark(xStart: node.cgFloat(0), xEnd: node.cgFloat(1), y: node.plottable(2, as: Int.self)))
    case (.double): return AnyChartContent(RuleMark(xStart: node.cgFloat(0), xEnd: node.cgFloat(1), y: node.plottable(2, as: Double.self)))
    default: return AnyChartContent(RuleMark(xStart: node.cgFloat(0), xEnd: node.cgFloat(1), y: node.plottable(2, as: Date.self)))
    }
}

@MainActor @inline(never)
private func chart435(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch (node.plottableKind(0)) {
    case (.string): return AnyChartContent(RuleMark(xStart: node.plottable(0, as: String.self), xEnd: node.plottable(1, as: String.self), y: node.cgFloat(2)))
    case (.int): return AnyChartContent(RuleMark(xStart: node.plottable(0, as: Int.self), xEnd: node.plottable(1, as: Int.self), y: node.cgFloat(2)))
    case (.double): return AnyChartContent(RuleMark(xStart: node.plottable(0, as: Double.self), xEnd: node.plottable(1, as: Double.self), y: node.cgFloat(2)))
    default: return AnyChartContent(RuleMark(xStart: node.plottable(0, as: Date.self), xEnd: node.plottable(1, as: Date.self), y: node.cgFloat(2)))
    }
}

@MainActor @inline(never)
private func chart436(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch (node.plottableKind(0), node.plottableKind(2)) {
    case (.string, .string): return AnyChartContent(RuleMark(xStart: node.plottable(0, as: String.self), xEnd: node.plottable(1, as: String.self), y: node.plottable(2, as: String.self)))
    case (.string, .int): return AnyChartContent(RuleMark(xStart: node.plottable(0, as: String.self), xEnd: node.plottable(1, as: String.self), y: node.plottable(2, as: Int.self)))
    case (.string, .double): return AnyChartContent(RuleMark(xStart: node.plottable(0, as: String.self), xEnd: node.plottable(1, as: String.self), y: node.plottable(2, as: Double.self)))
    case (.string, .date): return AnyChartContent(RuleMark(xStart: node.plottable(0, as: String.self), xEnd: node.plottable(1, as: String.self), y: node.plottable(2, as: Date.self)))
    case (.int, .string): return AnyChartContent(RuleMark(xStart: node.plottable(0, as: Int.self), xEnd: node.plottable(1, as: Int.self), y: node.plottable(2, as: String.self)))
    case (.int, .int): return AnyChartContent(RuleMark(xStart: node.plottable(0, as: Int.self), xEnd: node.plottable(1, as: Int.self), y: node.plottable(2, as: Int.self)))
    case (.int, .double): return AnyChartContent(RuleMark(xStart: node.plottable(0, as: Int.self), xEnd: node.plottable(1, as: Int.self), y: node.plottable(2, as: Double.self)))
    case (.int, .date): return AnyChartContent(RuleMark(xStart: node.plottable(0, as: Int.self), xEnd: node.plottable(1, as: Int.self), y: node.plottable(2, as: Date.self)))
    case (.double, .string): return AnyChartContent(RuleMark(xStart: node.plottable(0, as: Double.self), xEnd: node.plottable(1, as: Double.self), y: node.plottable(2, as: String.self)))
    case (.double, .int): return AnyChartContent(RuleMark(xStart: node.plottable(0, as: Double.self), xEnd: node.plottable(1, as: Double.self), y: node.plottable(2, as: Int.self)))
    case (.double, .double): return AnyChartContent(RuleMark(xStart: node.plottable(0, as: Double.self), xEnd: node.plottable(1, as: Double.self), y: node.plottable(2, as: Double.self)))
    case (.double, .date): return AnyChartContent(RuleMark(xStart: node.plottable(0, as: Double.self), xEnd: node.plottable(1, as: Double.self), y: node.plottable(2, as: Date.self)))
    case (.date, .string): return AnyChartContent(RuleMark(xStart: node.plottable(0, as: Date.self), xEnd: node.plottable(1, as: Date.self), y: node.plottable(2, as: String.self)))
    case (.date, .int): return AnyChartContent(RuleMark(xStart: node.plottable(0, as: Date.self), xEnd: node.plottable(1, as: Date.self), y: node.plottable(2, as: Int.self)))
    case (.date, .double): return AnyChartContent(RuleMark(xStart: node.plottable(0, as: Date.self), xEnd: node.plottable(1, as: Date.self), y: node.plottable(2, as: Double.self)))
    default: return AnyChartContent(RuleMark(xStart: node.plottable(0, as: Date.self), xEnd: node.plottable(1, as: Date.self), y: node.plottable(2, as: Date.self)))
    }
}

@MainActor @inline(never)
private func view437(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    guard node.views(1).count == 1 else { return AnyView(ScrollView((valueArgument_Axis_Set(node.argumentValue(0), tokens) ?? .vertical), content: { ChildViews(nodes: node.views(1), tokens: tokens) })) }
    return AnyView(ScrollView((valueArgument_Axis_Set(node.argumentValue(0), tokens) ?? .vertical), content: { NodeView(node: node.views(1)[0], tokens: tokens) }))
}

@MainActor @inline(never)
private func view438(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    guard node.views(2).count == 1 else { return AnyView(ScrollView((valueArgument_Axis_Set(node.argumentValue(0), tokens) ?? .vertical), showsIndicators: (node.bool(1) ?? true), content: { ChildViews(nodes: node.views(2), tokens: tokens) })) }
    return AnyView(ScrollView((valueArgument_Axis_Set(node.argumentValue(0), tokens) ?? .vertical), showsIndicators: (node.bool(1) ?? true), content: { NodeView(node: node.views(2)[0], tokens: tokens) }))
}

@MainActor @inline(never)
private func view439(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Section(content: { ChildViews(nodes: node.views(1), tokens: tokens) }, header: { isolatedText(node.key(0, tokens) ?? LocalizedStringKey("")) }))
}

@MainActor @inline(never)
private func view441(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Section((node.resource(0) ?? LocalizedStringResource(stringLiteral: "")), content: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view443(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Section((node.string(0) ?? ""), content: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view445(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Section(content: { ChildViews(nodes: node.views(0), tokens: tokens) }))
}

@MainActor @inline(never)
private func view446(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Section(content: { ChildViews(nodes: node.views(0), tokens: tokens) }, footer: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view447(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Section(content: { ChildViews(nodes: node.views(0), tokens: tokens) }, header: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view448(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Section(content: { ChildViews(nodes: node.views(0), tokens: tokens) }, header: { ChildViews(nodes: node.views(1), tokens: tokens) }, footer: { ChildViews(nodes: node.views(2), tokens: tokens) }))
}

@MainActor @inline(never)
private func view449(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Section(footer: renderView(node.view(0), tokens), content: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view450(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Section(header: renderView(node.view(0), tokens), content: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view451(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Section(header: renderView(node.view(0), tokens), footer: renderView(node.view(1), tokens), content: { ChildViews(nodes: node.views(2), tokens: tokens) }))
}

@MainActor @inline(never)
private func chart453(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch (node.plottableKind(0)) {
    case (.string): return AnyChartContent(SectorMark(angle: node.plottable(0, as: String.self), innerRadius: (valueArgument_MarkDimension(node.argumentValue(1), tokens) ?? .automatic), outerRadius: (valueArgument_MarkDimension(node.argumentValue(2), tokens) ?? .automatic), angularInset: node.cgFloat(3)))
    case (.int): return AnyChartContent(SectorMark(angle: node.plottable(0, as: Int.self), innerRadius: (valueArgument_MarkDimension(node.argumentValue(1), tokens) ?? .automatic), outerRadius: (valueArgument_MarkDimension(node.argumentValue(2), tokens) ?? .automatic), angularInset: node.cgFloat(3)))
    default: return AnyChartContent(SectorMark(angle: node.plottable(0, as: Double.self), innerRadius: (valueArgument_MarkDimension(node.argumentValue(1), tokens) ?? .automatic), outerRadius: (valueArgument_MarkDimension(node.argumentValue(2), tokens) ?? .automatic), angularInset: node.cgFloat(3)))
    }
}

@MainActor @inline(never)
private func view454(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    let shape = node.view(0)
    switch shape.api {
    case 39: return AnyView(shape39(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens))))
    case 85: return AnyView(shape85(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens))))
    case 86: return AnyView(shape86(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens))))
    case 87: return AnyView(shape87(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens))))
    case 88: return AnyView(shape88(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens))))
    case 133: return AnyView(shape133(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens))))
    case 134: return AnyView(shape134(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens))))
    case 148: return AnyView(shape148(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens))))
    case 149: return AnyView(shape149(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens))))
    case 150: return AnyView(shape150(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens))))
    case 151: return AnyView(shape151(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens))))
    case 152: return AnyView(shape152(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens))))
    case 153: return AnyView(shape153(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens))))
    case 154: return AnyView(shape154(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens))))
    case 155: return AnyView(shape155(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens))))
    case 156: return AnyView(shape156(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens))))
    case 157: return AnyView(shape157(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens))))
    case 158: return AnyView(shape158(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens))))
    case 159: return AnyView(shape159(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens))))
    case 160: return AnyView(shape160(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens))))
    case 161: return AnyView(shape161(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens))))
    case 162: return AnyView(shape162(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens))))
    case 163: return AnyView(shape163(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens))))
    case 164: return AnyView(shape164(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens))))
    case 165: return AnyView(shape165(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens))))
    case 166: return AnyView(shape166(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens))))
    case 188: return AnyView(shape188(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens))))
    case 202: return AnyView(shape202(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens))))
    case 203: return AnyView(shape203(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens))))
    case 383: return AnyView(shape383(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens))))
    case 414: return AnyView(shape414(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens))))
    case 415: return AnyView(shape415(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens))))
    case 426: return AnyView(shape426(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens))))
    case 428: return AnyView(shape428(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens))))
    case 591: if #available(macOS 27.0, iOS 27.0, *) { return AnyView(shape591(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)))) } else { return AnyView(EmptyView()) }
    case 614: return AnyView(shape614(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens))))
    case 616: return AnyView(shape616(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens))))
    case -60: return AnyView(enginePath(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens))))
    case -61: return AnyView(engineTransformedShape(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens))))
    case -64: return AnyView(engineCustomShape(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens))))
    default: return AnyView(EmptyView())
    }
}

@MainActor @inline(never)
private func view455(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    let shape = node.view(0)
    switch shape.api {
    case 39: return AnyView(shape39(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? AnyShapeStyle(.foreground))))
    case 85: return AnyView(shape85(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? AnyShapeStyle(.foreground))))
    case 86: return AnyView(shape86(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? AnyShapeStyle(.foreground))))
    case 87: return AnyView(shape87(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? AnyShapeStyle(.foreground))))
    case 88: return AnyView(shape88(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? AnyShapeStyle(.foreground))))
    case 133: return AnyView(shape133(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? AnyShapeStyle(.foreground))))
    case 134: return AnyView(shape134(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? AnyShapeStyle(.foreground))))
    case 148: return AnyView(shape148(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? AnyShapeStyle(.foreground))))
    case 149: return AnyView(shape149(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? AnyShapeStyle(.foreground))))
    case 150: return AnyView(shape150(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? AnyShapeStyle(.foreground))))
    case 151: return AnyView(shape151(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? AnyShapeStyle(.foreground))))
    case 152: return AnyView(shape152(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? AnyShapeStyle(.foreground))))
    case 153: return AnyView(shape153(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? AnyShapeStyle(.foreground))))
    case 154: return AnyView(shape154(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? AnyShapeStyle(.foreground))))
    case 155: return AnyView(shape155(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? AnyShapeStyle(.foreground))))
    case 156: return AnyView(shape156(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? AnyShapeStyle(.foreground))))
    case 157: return AnyView(shape157(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? AnyShapeStyle(.foreground))))
    case 158: return AnyView(shape158(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? AnyShapeStyle(.foreground))))
    case 159: return AnyView(shape159(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? AnyShapeStyle(.foreground))))
    case 160: return AnyView(shape160(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? AnyShapeStyle(.foreground))))
    case 161: return AnyView(shape161(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? AnyShapeStyle(.foreground))))
    case 162: return AnyView(shape162(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? AnyShapeStyle(.foreground))))
    case 163: return AnyView(shape163(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? AnyShapeStyle(.foreground))))
    case 164: return AnyView(shape164(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? AnyShapeStyle(.foreground))))
    case 165: return AnyView(shape165(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? AnyShapeStyle(.foreground))))
    case 166: return AnyView(shape166(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? AnyShapeStyle(.foreground))))
    case 188: return AnyView(shape188(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? AnyShapeStyle(.foreground))))
    case 202: return AnyView(shape202(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? AnyShapeStyle(.foreground))))
    case 203: return AnyView(shape203(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? AnyShapeStyle(.foreground))))
    case 383: return AnyView(shape383(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? AnyShapeStyle(.foreground))))
    case 414: return AnyView(shape414(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? AnyShapeStyle(.foreground))))
    case 415: return AnyView(shape415(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? AnyShapeStyle(.foreground))))
    case 426: return AnyView(shape426(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? AnyShapeStyle(.foreground))))
    case 428: return AnyView(shape428(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? AnyShapeStyle(.foreground))))
    case 591: if #available(macOS 27.0, iOS 27.0, *) { return AnyView(shape591(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? AnyShapeStyle(.foreground)))) } else { return AnyView(EmptyView()) }
    case 614: return AnyView(shape614(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? AnyShapeStyle(.foreground))))
    case 616: return AnyView(shape616(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? AnyShapeStyle(.foreground))))
    case -60: return AnyView(enginePath(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? AnyShapeStyle(.foreground))))
    case -61: return AnyView(engineTransformedShape(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? AnyShapeStyle(.foreground))))
    case -64: return AnyView(engineCustomShape(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? AnyShapeStyle(.foreground))))
    default: return AnyView(EmptyView())
    }
}

@MainActor @inline(never)
private func view456(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    let shape = node.view(0)
    switch shape.api {
    case 39: return AnyView(shape39(shape, tokens).fill())
    case 85: return AnyView(shape85(shape, tokens).fill())
    case 86: return AnyView(shape86(shape, tokens).fill())
    case 87: return AnyView(shape87(shape, tokens).fill())
    case 88: return AnyView(shape88(shape, tokens).fill())
    case 133: return AnyView(shape133(shape, tokens).fill())
    case 134: return AnyView(shape134(shape, tokens).fill())
    case 148: return AnyView(shape148(shape, tokens).fill())
    case 149: return AnyView(shape149(shape, tokens).fill())
    case 150: return AnyView(shape150(shape, tokens).fill())
    case 151: return AnyView(shape151(shape, tokens).fill())
    case 152: return AnyView(shape152(shape, tokens).fill())
    case 153: return AnyView(shape153(shape, tokens).fill())
    case 154: return AnyView(shape154(shape, tokens).fill())
    case 155: return AnyView(shape155(shape, tokens).fill())
    case 156: return AnyView(shape156(shape, tokens).fill())
    case 157: return AnyView(shape157(shape, tokens).fill())
    case 158: return AnyView(shape158(shape, tokens).fill())
    case 159: return AnyView(shape159(shape, tokens).fill())
    case 160: return AnyView(shape160(shape, tokens).fill())
    case 161: return AnyView(shape161(shape, tokens).fill())
    case 162: return AnyView(shape162(shape, tokens).fill())
    case 163: return AnyView(shape163(shape, tokens).fill())
    case 164: return AnyView(shape164(shape, tokens).fill())
    case 165: return AnyView(shape165(shape, tokens).fill())
    case 166: return AnyView(shape166(shape, tokens).fill())
    case 188: return AnyView(shape188(shape, tokens).fill())
    case 202: return AnyView(shape202(shape, tokens).fill())
    case 203: return AnyView(shape203(shape, tokens).fill())
    case 383: return AnyView(shape383(shape, tokens).fill())
    case 414: return AnyView(shape414(shape, tokens).fill())
    case 415: return AnyView(shape415(shape, tokens).fill())
    case 426: return AnyView(shape426(shape, tokens).fill())
    case 428: return AnyView(shape428(shape, tokens).fill())
    case 591: if #available(macOS 27.0, iOS 27.0, *) { return AnyView(shape591(shape, tokens).fill()) } else { return AnyView(EmptyView()) }
    case 614: return AnyView(shape614(shape, tokens).fill())
    case 616: return AnyView(shape616(shape, tokens).fill())
    case -60: return AnyView(enginePath(shape, tokens).fill())
    case -61: return AnyView(engineTransformedShape(shape, tokens).fill())
    case -64: return AnyView(engineCustomShape(shape, tokens).fill())
    default: return AnyView(EmptyView())
    }
}

@MainActor @inline(never)
private func view457(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    let shape = node.view(0)
    switch shape.api {
    case 39: return AnyView(shape39(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1)))
    case 85: return AnyView(shape85(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1)))
    case 86: return AnyView(shape86(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1)))
    case 87: return AnyView(shape87(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1)))
    case 88: return AnyView(shape88(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1)))
    case 133: return AnyView(shape133(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1)))
    case 134: return AnyView(shape134(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1)))
    case 148: return AnyView(shape148(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1)))
    case 149: return AnyView(shape149(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1)))
    case 150: return AnyView(shape150(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1)))
    case 151: return AnyView(shape151(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1)))
    case 152: return AnyView(shape152(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1)))
    case 153: return AnyView(shape153(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1)))
    case 154: return AnyView(shape154(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1)))
    case 155: return AnyView(shape155(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1)))
    case 156: return AnyView(shape156(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1)))
    case 157: return AnyView(shape157(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1)))
    case 158: return AnyView(shape158(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1)))
    case 159: return AnyView(shape159(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1)))
    case 160: return AnyView(shape160(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1)))
    case 161: return AnyView(shape161(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1)))
    case 162: return AnyView(shape162(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1)))
    case 163: return AnyView(shape163(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1)))
    case 164: return AnyView(shape164(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1)))
    case 165: return AnyView(shape165(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1)))
    case 166: return AnyView(shape166(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1)))
    case 188: return AnyView(shape188(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1)))
    case 202: return AnyView(shape202(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1)))
    case 203: return AnyView(shape203(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1)))
    case 383: return AnyView(shape383(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1)))
    case 414: return AnyView(shape414(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1)))
    case 415: return AnyView(shape415(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1)))
    case 426: return AnyView(shape426(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1)))
    case 428: return AnyView(shape428(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1)))
    case 591: if #available(macOS 27.0, iOS 27.0, *) { return AnyView(shape591(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1))) } else { return AnyView(EmptyView()) }
    case 614: return AnyView(shape614(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1)))
    case 616: return AnyView(shape616(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1)))
    case -60: return AnyView(enginePath(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1)))
    case -61: return AnyView(engineTransformedShape(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1)))
    case -64: return AnyView(engineCustomShape(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1)))
    default: return AnyView(EmptyView())
    }
}

@MainActor @inline(never)
private func view458(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    let shape = node.view(0)
    switch shape.api {
    case 39: return AnyView(shape39(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 85: return AnyView(shape85(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 86: return AnyView(shape86(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 87: return AnyView(shape87(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 88: return AnyView(shape88(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 133: return AnyView(shape133(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 134: return AnyView(shape134(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 148: return AnyView(shape148(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 149: return AnyView(shape149(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 150: return AnyView(shape150(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 151: return AnyView(shape151(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 152: return AnyView(shape152(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 153: return AnyView(shape153(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 154: return AnyView(shape154(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 155: return AnyView(shape155(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 156: return AnyView(shape156(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 157: return AnyView(shape157(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 158: return AnyView(shape158(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 159: return AnyView(shape159(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 160: return AnyView(shape160(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 161: return AnyView(shape161(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 162: return AnyView(shape162(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 163: return AnyView(shape163(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 164: return AnyView(shape164(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 165: return AnyView(shape165(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 166: return AnyView(shape166(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 188: return AnyView(shape188(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 202: return AnyView(shape202(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 203: return AnyView(shape203(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 383: return AnyView(shape383(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 414: return AnyView(shape414(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 415: return AnyView(shape415(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 426: return AnyView(shape426(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 428: return AnyView(shape428(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 591: if #available(macOS 27.0, iOS 27.0, *) { return AnyView(shape591(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true))) } else { return AnyView(EmptyView()) }
    case 614: return AnyView(shape614(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 616: return AnyView(shape616(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case -60: return AnyView(enginePath(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case -61: return AnyView(engineTransformedShape(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case -64: return AnyView(engineCustomShape(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    default: return AnyView(EmptyView())
    }
}

@MainActor @inline(never)
private func view461(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Slider(value: (tokens.doubleBinding(node, 0) ?? Binding.constant(0.0)), in: safeSliderRange((node.doubleRange(1) ?? 0.0...1.0), step: (node.double(2) ?? 1)), step: safeSliderStep((node.doubleRange(1) ?? 0.0...1.0), step: (node.double(2) ?? 1)), label: { ChildViews(nodes: node.views(3), tokens: tokens) }, minimumValueLabel: { ChildViews(nodes: node.views(4), tokens: tokens) }, maximumValueLabel: { ChildViews(nodes: node.views(5), tokens: tokens) }))
}

@MainActor @inline(never)
private func view462(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Slider(value: (tokens.doubleBinding(node, 0) ?? Binding.constant(0.0)), in: safeSliderRange((node.doubleRange(1) ?? 0.0...1.0), step: (node.double(2) ?? 1)), step: safeSliderStep((node.doubleRange(1) ?? 0.0...1.0), step: (node.double(2) ?? 1)), label: { ChildViews(nodes: node.views(3), tokens: tokens) }))
}

@MainActor @inline(never)
private func view463(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Slider(value: (tokens.doubleBinding(node, 0) ?? Binding.constant(0.0)), in: safeSliderRange((node.doubleRange(1) ?? 0.0...1.0), step: (node.double(2) ?? 1)), step: safeSliderStep((node.doubleRange(1) ?? 0.0...1.0), step: (node.double(2) ?? 1))))
}

@MainActor @inline(never)
private func view464(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Slider(value: (tokens.doubleBinding(node, 0) ?? Binding.constant(0.0)), in: safeSliderRange((node.doubleRange(1) ?? 0.0...1.0), step: (node.double(2) ?? 1)), step: safeSliderStep((node.doubleRange(1) ?? 0.0...1.0), step: (node.double(2) ?? 1)), label: { ChildViews(nodes: node.views(4), tokens: tokens) }))
}

@MainActor @inline(never)
private func view466(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Slider(value: (tokens.doubleBinding(node, 0) ?? Binding.constant(0.0)), in: (node.doubleRange(1) ?? 0...1), label: { ChildViews(nodes: node.views(2), tokens: tokens) }, minimumValueLabel: { ChildViews(nodes: node.views(3), tokens: tokens) }, maximumValueLabel: { ChildViews(nodes: node.views(4), tokens: tokens) }))
}

@MainActor @inline(never)
private func view467(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Slider(value: (tokens.doubleBinding(node, 0) ?? Binding.constant(0.0)), in: (node.doubleRange(1) ?? 0...1), label: { ChildViews(nodes: node.views(2), tokens: tokens) }))
}

@MainActor @inline(never)
private func view468(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Slider(value: (tokens.doubleBinding(node, 0) ?? Binding.constant(0.0)), in: (node.doubleRange(1) ?? 0...1)))
}

@MainActor @inline(never)
private func view469(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Slider(value: (tokens.doubleBinding(node, 0) ?? Binding.constant(0.0)), in: (node.doubleRange(1) ?? 0...1), label: { ChildViews(nodes: node.views(3), tokens: tokens) }))
}

@MainActor @inline(never)
private func view471(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Spacer(minLength: node.cgFloat(0)))
}

@MainActor @inline(never)
private func view473(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Stepper(value: (tokens.doubleBinding(node, 1) ?? Binding.constant(0.0)), in: (node.doubleRange(2) ?? 0.0...1.0), step: (node.double(3) ?? 1), label: { isolatedText(node.key(0, tokens) ?? LocalizedStringKey("")) }))
}

@MainActor @inline(never)
private func view474(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Stepper(value: (tokens.doubleBinding(node, 1) ?? Binding.constant(0.0)), step: (node.double(2) ?? 1), label: { isolatedText(node.key(0, tokens) ?? LocalizedStringKey("")) }))
}

@MainActor @inline(never)
private func view475(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Stepper(value: (tokens.intBinding(node, 1) ?? Binding.constant(0)), in: (node.intRange(2) ?? 0...1), step: (node.int(3) ?? 1), label: { isolatedText(node.key(0, tokens) ?? LocalizedStringKey("")) }))
}

@MainActor @inline(never)
private func view476(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Stepper(value: (tokens.intBinding(node, 1) ?? Binding.constant(0)), step: (node.int(2) ?? 1), label: { isolatedText(node.key(0, tokens) ?? LocalizedStringKey("")) }))
}

@MainActor @inline(never)
private func view480(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Stepper((node.resource(0) ?? LocalizedStringResource(stringLiteral: "")), value: (tokens.doubleBinding(node, 1) ?? Binding.constant(0.0)), in: (node.doubleRange(2) ?? 0.0...1.0), step: (node.double(3) ?? 1)))
}

@MainActor @inline(never)
private func view481(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Stepper((node.resource(0) ?? LocalizedStringResource(stringLiteral: "")), value: (tokens.doubleBinding(node, 1) ?? Binding.constant(0.0)), step: (node.double(2) ?? 1)))
}

@MainActor @inline(never)
private func view482(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Stepper((node.resource(0) ?? LocalizedStringResource(stringLiteral: "")), value: (tokens.intBinding(node, 1) ?? Binding.constant(0)), in: (node.intRange(2) ?? 0...1), step: (node.int(3) ?? 1)))
}

@MainActor @inline(never)
private func view483(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Stepper((node.resource(0) ?? LocalizedStringResource(stringLiteral: "")), value: (tokens.intBinding(node, 1) ?? Binding.constant(0)), step: (node.int(2) ?? 1)))
}

@MainActor @inline(never)
private func view487(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Stepper((node.string(0) ?? ""), value: (tokens.doubleBinding(node, 1) ?? Binding.constant(0.0)), in: (node.doubleRange(2) ?? 0.0...1.0), step: (node.double(3) ?? 1)))
}

@MainActor @inline(never)
private func view488(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Stepper((node.string(0) ?? ""), value: (tokens.doubleBinding(node, 1) ?? Binding.constant(0.0)), step: (node.double(2) ?? 1)))
}

@MainActor @inline(never)
private func view489(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Stepper((node.string(0) ?? ""), value: (tokens.intBinding(node, 1) ?? Binding.constant(0)), in: (node.intRange(2) ?? 0...1), step: (node.int(3) ?? 1)))
}

@MainActor @inline(never)
private func view490(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Stepper((node.string(0) ?? ""), value: (tokens.intBinding(node, 1) ?? Binding.constant(0)), step: (node.int(2) ?? 1)))
}

@MainActor @inline(never)
private func view495(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Stepper(value: (tokens.doubleBinding(node, 0) ?? Binding.constant(0.0)), in: (node.doubleRange(1) ?? 0.0...1.0), step: (node.double(2) ?? 1), label: { ChildViews(nodes: node.views(3), tokens: tokens) }))
}

@MainActor @inline(never)
private func view496(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Stepper(value: (tokens.doubleBinding(node, 0) ?? Binding.constant(0.0)), in: (node.doubleRange(1) ?? 0.0...1.0), step: (node.double(2) ?? 1), label: { ChildViews(nodes: node.views(4), tokens: tokens) }))
}

@MainActor @inline(never)
private func view497(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Stepper(value: (tokens.doubleBinding(node, 0) ?? Binding.constant(0.0)), step: (node.double(1) ?? 1), label: { ChildViews(nodes: node.views(2), tokens: tokens) }))
}

@MainActor @inline(never)
private func view498(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Stepper(value: (tokens.doubleBinding(node, 0) ?? Binding.constant(0.0)), step: (node.double(1) ?? 1), label: { ChildViews(nodes: node.views(3), tokens: tokens) }))
}

@MainActor @inline(never)
private func view499(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Stepper(value: (tokens.intBinding(node, 0) ?? Binding.constant(0)), in: (node.intRange(1) ?? 0...1), step: (node.int(2) ?? 1), label: { ChildViews(nodes: node.views(3), tokens: tokens) }))
}

@MainActor @inline(never)
private func view500(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Stepper(value: (tokens.intBinding(node, 0) ?? Binding.constant(0)), in: (node.intRange(1) ?? 0...1), step: (node.int(2) ?? 1), label: { ChildViews(nodes: node.views(4), tokens: tokens) }))
}

@MainActor @inline(never)
private func view501(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Stepper(value: (tokens.intBinding(node, 0) ?? Binding.constant(0)), step: (node.int(1) ?? 1), label: { ChildViews(nodes: node.views(2), tokens: tokens) }))
}

@MainActor @inline(never)
private func view502(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Stepper(value: (tokens.intBinding(node, 0) ?? Binding.constant(0)), step: (node.int(1) ?? 1), label: { ChildViews(nodes: node.views(3), tokens: tokens) }))
}

@MainActor @inline(never)
private func text505(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).accessibilityHeading((valueArgument_AccessibilityHeadingLevel(node.argumentValue(1), tokens) ?? value_AccessibilityHeadingLevel(0, tokens)))
}

@MainActor @inline(never)
private func text506(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).accessibilityLabel(isolatedText(node.key(1, tokens) ?? LocalizedStringKey("")))
}

@MainActor @inline(never)
private func text507(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).accessibilityLabel((node.resource(1) ?? LocalizedStringResource(stringLiteral: "")))
}

@MainActor @inline(never)
private func text508(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).accessibilityLabel((node.string(1) ?? ""))
}

@MainActor @inline(never)
private func text510(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).accessibilityTextContentType((valueArgument_AccessibilityTextContentType(node.argumentValue(1), tokens) ?? value_AccessibilityTextContentType(0, tokens)))
}

@MainActor @inline(never)
private func text511(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).baselineOffset((node.cgFloat(1) ?? 0))
}

@MainActor @inline(never)
private func text512(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).bold()
}

@MainActor @inline(never)
private func text513(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).bold((node.bool(1) ?? false))
}

@MainActor @inline(never)
private func text514(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).font(valueArgument_Font(node.argumentValue(1), tokens))
}

@MainActor @inline(never)
private func text515(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).fontDesign(valueArgument_Font_Design(node.argumentValue(1), tokens))
}

@MainActor @inline(never)
private func text516(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).fontWeight(valueArgument_Font_Weight(node.argumentValue(1), tokens))
}

@MainActor @inline(never)
private func text517(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).fontWidth(valueArgument_Font_Width(node.argumentValue(1), tokens))
}

@MainActor @inline(never)
private func text518(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).foregroundColor(valueArgument_Color(node.argumentValue(1), tokens))
}

@MainActor @inline(never)
private func text519(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).foregroundStyle((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)))
}

@MainActor @inline(never)
private func text520(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    Text((node.key(0, tokens) ?? LocalizedStringKey("")), tableName: node.string(1), bundle: programResourceBundle)
}

@MainActor @inline(never)
private func text521(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    Text((node.resource(0) ?? LocalizedStringResource(stringLiteral: "")))
}

@MainActor @inline(never)
private func text522(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    Text((node.string(0) ?? ""))
}

@MainActor @inline(never)
private func text529(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    Text(verbatim: (node.string(0) ?? ""))
}

@MainActor @inline(never)
private func text530(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).italic()
}

@MainActor @inline(never)
private func text531(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).italic((node.bool(1) ?? false))
}

@MainActor @inline(never)
private func text532(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).kerning((node.cgFloat(1) ?? 0))
}

@MainActor @inline(never)
private func text533(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).monospaced((node.bool(1) ?? true))
}

@MainActor @inline(never)
private func text534(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).monospacedDigit()
}

@MainActor @inline(never)
private func text535(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).speechAdjustedPitch((node.double(1) ?? 0))
}

@MainActor @inline(never)
private func text536(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).speechAlwaysIncludesPunctuation((node.bool(1) ?? true))
}

@MainActor @inline(never)
private func text537(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).speechAnnouncementsQueued((node.bool(1) ?? true))
}

@MainActor @inline(never)
private func text538(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).speechSpellsOutCharacters((node.bool(1) ?? true))
}

@MainActor @inline(never)
private func text539(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).strikethrough((node.bool(1) ?? true), color: valueArgument_Color(node.argumentValue(2), tokens))
}

@MainActor @inline(never)
private func text540(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).strikethrough((node.bool(1) ?? true), pattern: (valueArgument_Text_LineStyle_Pattern(node.argumentValue(2), tokens) ?? value_Text_LineStyle_Pattern(0, tokens)), color: valueArgument_Color(node.argumentValue(3), tokens))
}

@MainActor @inline(never)
private func text541(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).textScale((valueArgument_Text_Scale(node.argumentValue(1), tokens) ?? value_Text_Scale(0, tokens)), isEnabled: (node.bool(2) ?? true))
}

@MainActor @inline(never)
private func text542(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).tracking((node.cgFloat(1) ?? 0))
}

@MainActor @inline(never)
private func text544(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).typesettingLanguage((valueArgument_TypesettingLanguage(node.argumentValue(1), tokens) ?? value_TypesettingLanguage(0, tokens)), isEnabled: (node.bool(2) ?? true))
}

@MainActor @inline(never)
private func text545(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).underline((node.bool(1) ?? true), color: valueArgument_Color(node.argumentValue(2), tokens))
}

@MainActor @inline(never)
private func text546(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).underline((node.bool(1) ?? true), pattern: (valueArgument_Text_LineStyle_Pattern(node.argumentValue(2), tokens) ?? value_Text_LineStyle_Pattern(0, tokens)), color: valueArgument_Color(node.argumentValue(3), tokens))
}

@MainActor @inline(never)
private func view547(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(TextEditor(text: (tokens.stringBinding(node, 0) ?? Binding.constant(""))))
}

@MainActor @inline(never)
private func view550(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(TextField(text: (tokens.stringBinding(node, 1) ?? Binding.constant("")), label: { isolatedText(node.key(0, tokens) ?? LocalizedStringKey("")) }))
}

@MainActor @inline(never)
private func view551(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(TextField(text: (tokens.stringBinding(node, 1) ?? Binding.constant("")), axis: (valueArgument_Axis(node.argumentValue(2), tokens) ?? value_Axis(0, tokens)), label: { isolatedText(node.key(0, tokens) ?? LocalizedStringKey("")) }))
}

@MainActor @inline(never)
private func view564(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(TextField((node.resource(0) ?? LocalizedStringResource(stringLiteral: "")), text: (tokens.stringBinding(node, 1) ?? Binding.constant(""))))
}

@MainActor @inline(never)
private func view565(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(TextField((node.resource(0) ?? LocalizedStringResource(stringLiteral: "")), text: (tokens.stringBinding(node, 1) ?? Binding.constant("")), axis: (valueArgument_Axis(node.argumentValue(2), tokens) ?? value_Axis(0, tokens))))
}

@MainActor @inline(never)
private func view572(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(TextField((node.string(0) ?? ""), text: (tokens.stringBinding(node, 1) ?? Binding.constant(""))))
}

@MainActor @inline(never)
private func view573(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(TextField((node.string(0) ?? ""), text: (tokens.stringBinding(node, 1) ?? Binding.constant("")), axis: (valueArgument_Axis(node.argumentValue(2), tokens) ?? value_Axis(0, tokens))))
}

@MainActor @inline(never)
private func view586(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(TextField(text: (tokens.stringBinding(node, 0) ?? Binding.constant("")), axis: (valueArgument_Axis(node.argumentValue(2), tokens) ?? value_Axis(0, tokens)), label: { ChildViews(nodes: node.views(3), tokens: tokens) }))
}

@MainActor @inline(never)
private func view587(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(TextField(text: (tokens.stringBinding(node, 0) ?? Binding.constant("")), label: { ChildViews(nodes: node.views(2), tokens: tokens) }))
}

@available(macOS 27.0, iOS 27.0, *)
@MainActor @inline(never)
private func view591(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(TextInputBorderShape.textInputBorder)
}

@MainActor @inline(never)
private func view594(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Toggle(isOn: (tokens.boolBinding(node, 1) ?? Binding.constant(false)), label: { isolatedText(node.key(0, tokens) ?? LocalizedStringKey("")) }))
}

@MainActor @inline(never)
private func view596(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Toggle(isOn: (tokens.boolBinding(node, 2) ?? Binding.constant(false)), label: { Label(title: { isolatedText(node.key(0, tokens) ?? LocalizedStringKey("")) }, icon: { Image(systemName: (node.string(1) ?? "")) }) }))
}

@MainActor @inline(never)
private func view600(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Toggle((node.resource(0) ?? LocalizedStringResource(stringLiteral: "")), isOn: (tokens.boolBinding(node, 1) ?? Binding.constant(false))))
}

@MainActor @inline(never)
private func view602(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Toggle((node.resource(0) ?? LocalizedStringResource(stringLiteral: "")), systemImage: (node.string(1) ?? ""), isOn: (tokens.boolBinding(node, 2) ?? Binding.constant(false))))
}

@MainActor @inline(never)
private func view606(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Toggle((node.string(0) ?? ""), isOn: (tokens.boolBinding(node, 1) ?? Binding.constant(false))))
}

@MainActor @inline(never)
private func view608(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Toggle((node.string(0) ?? ""), systemImage: (node.string(1) ?? ""), isOn: (tokens.boolBinding(node, 2) ?? Binding.constant(false))))
}

@MainActor @inline(never)
private func view611(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Toggle(isOn: (tokens.boolBinding(node, 0) ?? Binding.constant(false)), label: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view614(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(UnevenRoundedRectangle(topLeadingRadius: (node.cgFloat(0) ?? 0), bottomLeadingRadius: (node.cgFloat(1) ?? 0), bottomTrailingRadius: (node.cgFloat(2) ?? 0), topTrailingRadius: (node.cgFloat(3) ?? 0), style: (valueArgument_RoundedCornerStyle(node.argumentValue(4), tokens) ?? .continuous)))
}

@MainActor @inline(never)
private func view616(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(UnevenRoundedRectangle.rect(topLeadingRadius: (node.cgFloat(0) ?? 0), bottomLeadingRadius: (node.cgFloat(1) ?? 0), bottomTrailingRadius: (node.cgFloat(2) ?? 0), topTrailingRadius: (node.cgFloat(3) ?? 0), style: (valueArgument_RoundedCornerStyle(node.argumentValue(4), tokens) ?? .continuous)))
}

@MainActor @inline(never)
private func value617(_ node: ViewNode, _ tokens: RenderContext) -> UnitPoint? {
    UnitPoint()
}

@MainActor @inline(never)
private func value618(_ node: ViewNode, _ tokens: RenderContext) -> UnitPoint? {
    UnitPoint(x: (node.cgFloat(0) ?? 0), y: (node.cgFloat(1) ?? 0))
}

@MainActor @inline(never)
private func view619(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(VStack(alignment: (valueArgument_HorizontalAlignment(node.argumentValue(0), tokens) ?? .center), spacing: node.cgFloat(1), content: { ChildViews(nodes: node.views(2), tokens: tokens) }))
}

@MainActor @inline(never)
private func view620(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).accentColor(valueArgument_Color(node.argumentValue(1), tokens)))
}

@MainActor @inline(never)
private func view621(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).accessibilityActions({ ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view622(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).accessibilityActions(category: (valueArgument_AccessibilityActionCategory(node.argumentValue(1), tokens) ?? value_AccessibilityActionCategory(0, tokens)), { ChildViews(nodes: node.views(2), tokens: tokens) }))
}

@MainActor @inline(never)
private func view623(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).accessibilityAddTraits((valueArgument_AccessibilityTraits(node.argumentValue(1), tokens) ?? value_AccessibilityTraits(0, tokens))))
}

@MainActor @inline(never)
private func view624(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).accessibilityChildren(children: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view625(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).accessibilityElement(children: (valueArgument_AccessibilityChildBehavior(node.argumentValue(1), tokens) ?? .ignore)))
}

@MainActor @inline(never)
private func view626(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).accessibilityHidden((node.bool(1) ?? false)))
}

@MainActor @inline(never)
private func view627(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).accessibilityHidden((node.bool(1) ?? false), isEnabled: (node.bool(2) ?? false)))
}

@MainActor @inline(never)
private func view628(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).accessibilityHint(isolatedText(node.key(1, tokens) ?? LocalizedStringKey(""))))
}

@MainActor @inline(never)
private func view629(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).accessibilityHint(isolatedText(node.key(1, tokens) ?? LocalizedStringKey("")), isEnabled: (node.bool(2) ?? false)))
}

@MainActor @inline(never)
private func view630(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).accessibilityHint((node.resource(1) ?? LocalizedStringResource(stringLiteral: ""))))
}

@MainActor @inline(never)
private func view631(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).accessibilityHint((node.resource(1) ?? LocalizedStringResource(stringLiteral: "")), isEnabled: (node.bool(2) ?? false)))
}

@MainActor @inline(never)
private func view632(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).accessibilityHint((node.string(1) ?? "")))
}

@MainActor @inline(never)
private func view633(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).accessibilityHint((node.string(1) ?? ""), isEnabled: (node.bool(2) ?? false)))
}

@MainActor @inline(never)
private func view636(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).accessibilityIgnoresInvertColors((node.bool(1) ?? true)))
}

@MainActor @inline(never)
private func view637(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).accessibilityLabel(isolatedText(node.key(1, tokens) ?? LocalizedStringKey(""))))
}

@MainActor @inline(never)
private func view638(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).accessibilityLabel(isolatedText(node.key(1, tokens) ?? LocalizedStringKey("")), isEnabled: (node.bool(2) ?? false)))
}

@MainActor @inline(never)
private func view639(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).accessibilityLabel((node.resource(1) ?? LocalizedStringResource(stringLiteral: ""))))
}

@MainActor @inline(never)
private func view640(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).accessibilityLabel((node.resource(1) ?? LocalizedStringResource(stringLiteral: "")), isEnabled: (node.bool(2) ?? false)))
}

@MainActor @inline(never)
private func view641(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).accessibilityLabel((node.string(1) ?? "")))
}

@MainActor @inline(never)
private func view642(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).accessibilityLabel((node.string(1) ?? ""), isEnabled: (node.bool(2) ?? false)))
}

@MainActor @inline(never)
private func view646(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).accessibilityRepresentation(representation: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view647(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).accessibilityShowsLargeContentViewer())
}

@MainActor @inline(never)
private func view648(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).accessibilityShowsLargeContentViewer({ ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view649(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).accessibilityValue(isolatedText(node.key(1, tokens) ?? LocalizedStringKey(""))))
}

@MainActor @inline(never)
private func view650(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).accessibilityValue(isolatedText(node.key(1, tokens) ?? LocalizedStringKey("")), isEnabled: (node.bool(2) ?? false)))
}

@MainActor @inline(never)
private func view651(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).accessibilityValue((node.resource(1) ?? LocalizedStringResource(stringLiteral: ""))))
}

@MainActor @inline(never)
private func view652(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).accessibilityValue((node.resource(1) ?? LocalizedStringResource(stringLiteral: "")), isEnabled: (node.bool(2) ?? false)))
}

@MainActor @inline(never)
private func view653(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).accessibilityValue((node.string(1) ?? "")))
}

@MainActor @inline(never)
private func view654(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).accessibilityValue((node.string(1) ?? ""), isEnabled: (node.bool(2) ?? false)))
}

@MainActor @inline(never)
private func view657(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).allowedDynamicRange(valueArgument_Image_DynamicRange(node.argumentValue(1), tokens)))
}

@MainActor @inline(never)
private func view658(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).allowsHitTesting((node.bool(1) ?? false)))
}

@MainActor @inline(never)
private func view659(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).allowsTightening((node.bool(1) ?? false)))
}

#if os(macOS)
@MainActor @inline(never)
private func view660(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).alternatingRowBackgrounds((valueArgument_AlternatingRowBackgroundBehavior(node.argumentValue(1), tokens) ?? .enabled)))
}
#endif

@MainActor @inline(never)
private func view661(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).animation(valueArgument_Animation(node.argumentValue(1), tokens)))
}

@MainActor @inline(never)
private func view664(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).aspectRatio(node.cgFloat(1), contentMode: (valueArgument_ContentMode(node.argumentValue(2), tokens) ?? value_ContentMode(0, tokens))))
}

@MainActor @inline(never)
private func view667(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).assistiveAccessNavigationIcon(systemImage: (node.string(1) ?? "")))
}

@MainActor @inline(never)
private func view668(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).autocorrectionDisabled((node.bool(1) ?? true)))
}

@MainActor @inline(never)
private func view669(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).background((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), ignoresSafeAreaEdges: (valueArgument_Edge_Set(node.argumentValue(2), tokens) ?? .all)))
}

@MainActor @inline(never)
private func view670(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    let shape = node.view(2)
    switch shape.api {
    case 85:
        let concreteShape = shape85(shape, tokens)
        return AnyView(renderView(node.view(0), tokens).background((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), in: concreteShape))
    case 86:
        let concreteShape = shape86(shape, tokens)
        return AnyView(renderView(node.view(0), tokens).background((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), in: concreteShape))
    case 87:
        let concreteShape = shape87(shape, tokens)
        return AnyView(renderView(node.view(0), tokens).background((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), in: concreteShape))
    case 88:
        let concreteShape = shape88(shape, tokens)
        return AnyView(renderView(node.view(0), tokens).background((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), in: concreteShape))
    case 133:
        let concreteShape = shape133(shape, tokens)
        return AnyView(renderView(node.view(0), tokens).background((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), in: concreteShape))
    case 134:
        let concreteShape = shape134(shape, tokens)
        return AnyView(renderView(node.view(0), tokens).background((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), in: concreteShape))
    case 165:
        let concreteShape = shape165(shape, tokens)
        return AnyView(renderView(node.view(0), tokens).background((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), in: concreteShape))
    case 166:
        let concreteShape = shape166(shape, tokens)
        return AnyView(renderView(node.view(0), tokens).background((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), in: concreteShape))
    case 202:
        let concreteShape = shape202(shape, tokens)
        return AnyView(renderView(node.view(0), tokens).background((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), in: concreteShape))
    case 203:
        let concreteShape = shape203(shape, tokens)
        return AnyView(renderView(node.view(0), tokens).background((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), in: concreteShape))
    case 414:
        let concreteShape = shape414(shape, tokens)
        return AnyView(renderView(node.view(0), tokens).background((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), in: concreteShape))
    case 415:
        let concreteShape = shape415(shape, tokens)
        return AnyView(renderView(node.view(0), tokens).background((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), in: concreteShape))
    case 426:
        let concreteShape = shape426(shape, tokens)
        return AnyView(renderView(node.view(0), tokens).background((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), in: concreteShape))
    case 428:
        let concreteShape = shape428(shape, tokens)
        return AnyView(renderView(node.view(0), tokens).background((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), in: concreteShape))
    case 591:
        guard #available(macOS 27.0, iOS 27.0, *) else { return AnyView(EmptyView()) }
        let concreteShape = shape591(shape, tokens)
        return AnyView(renderView(node.view(0), tokens).background((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), in: concreteShape))
    case 614:
        let concreteShape = shape614(shape, tokens)
        return AnyView(renderView(node.view(0), tokens).background((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), in: concreteShape))
    case 616:
        let concreteShape = shape616(shape, tokens)
        return AnyView(renderView(node.view(0), tokens).background((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), in: concreteShape))
    default: return AnyView(EmptyView())
    }
}

@MainActor @inline(never)
private func view671(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).background((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), in: shapeArgument(node.view(2), tokens)))
}

@MainActor @inline(never)
private func view672(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).background(renderView(node.view(1), tokens), alignment: (valueArgument_Alignment(node.argumentValue(2), tokens) ?? .center)))
}

@MainActor @inline(never)
private func view673(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).background(alignment: (valueArgument_Alignment(node.argumentValue(1), tokens) ?? .center), content: { ChildViews(nodes: node.views(2), tokens: tokens) }))
}

@MainActor @inline(never)
private func view674(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).background(ignoresSafeAreaEdges: (valueArgument_Edge_Set(node.argumentValue(1), tokens) ?? .all)))
}

@MainActor @inline(never)
private func view675(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    let shape = node.view(1)
    switch shape.api {
    case 85:
        let concreteShape = shape85(shape, tokens)
        return AnyView(renderView(node.view(0), tokens).background(in: concreteShape))
    case 86:
        let concreteShape = shape86(shape, tokens)
        return AnyView(renderView(node.view(0), tokens).background(in: concreteShape))
    case 87:
        let concreteShape = shape87(shape, tokens)
        return AnyView(renderView(node.view(0), tokens).background(in: concreteShape))
    case 88:
        let concreteShape = shape88(shape, tokens)
        return AnyView(renderView(node.view(0), tokens).background(in: concreteShape))
    case 133:
        let concreteShape = shape133(shape, tokens)
        return AnyView(renderView(node.view(0), tokens).background(in: concreteShape))
    case 134:
        let concreteShape = shape134(shape, tokens)
        return AnyView(renderView(node.view(0), tokens).background(in: concreteShape))
    case 165:
        let concreteShape = shape165(shape, tokens)
        return AnyView(renderView(node.view(0), tokens).background(in: concreteShape))
    case 166:
        let concreteShape = shape166(shape, tokens)
        return AnyView(renderView(node.view(0), tokens).background(in: concreteShape))
    case 202:
        let concreteShape = shape202(shape, tokens)
        return AnyView(renderView(node.view(0), tokens).background(in: concreteShape))
    case 203:
        let concreteShape = shape203(shape, tokens)
        return AnyView(renderView(node.view(0), tokens).background(in: concreteShape))
    case 414:
        let concreteShape = shape414(shape, tokens)
        return AnyView(renderView(node.view(0), tokens).background(in: concreteShape))
    case 415:
        let concreteShape = shape415(shape, tokens)
        return AnyView(renderView(node.view(0), tokens).background(in: concreteShape))
    case 426:
        let concreteShape = shape426(shape, tokens)
        return AnyView(renderView(node.view(0), tokens).background(in: concreteShape))
    case 428:
        let concreteShape = shape428(shape, tokens)
        return AnyView(renderView(node.view(0), tokens).background(in: concreteShape))
    case 591:
        guard #available(macOS 27.0, iOS 27.0, *) else { return AnyView(EmptyView()) }
        let concreteShape = shape591(shape, tokens)
        return AnyView(renderView(node.view(0), tokens).background(in: concreteShape))
    case 614:
        let concreteShape = shape614(shape, tokens)
        return AnyView(renderView(node.view(0), tokens).background(in: concreteShape))
    case 616:
        let concreteShape = shape616(shape, tokens)
        return AnyView(renderView(node.view(0), tokens).background(in: concreteShape))
    default: return AnyView(EmptyView())
    }
}

@MainActor @inline(never)
private func view676(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).background(in: shapeArgument(node.view(1), tokens)))
}

@MainActor @inline(never)
private func view677(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).backgroundExtensionEffect())
}

@MainActor @inline(never)
private func view678(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).backgroundExtensionEffect(isEnabled: (node.bool(1) ?? false)))
}

@MainActor @inline(never)
private func view679(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).backgroundStyle((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens))))
}

@MainActor @inline(never)
private func view680(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).badge((node.int(1) ?? 0)))
}

@MainActor @inline(never)
private func view681(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).badge(node.key(1, tokens).map(isolatedText)))
}

@MainActor @inline(never)
private func view682(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).badge(node.resource(1)))
}

@MainActor @inline(never)
private func view683(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).badge(node.string(1)))
}

@MainActor @inline(never)
private func view685(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).badgeProminence((valueArgument_BadgeProminence(node.argumentValue(1), tokens) ?? value_BadgeProminence(0, tokens))))
}

@MainActor @inline(never)
private func view686(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).baselineOffset((node.cgFloat(1) ?? 0)))
}

@MainActor @inline(never)
private func view687(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).blendMode((valueArgument_BlendMode(node.argumentValue(1), tokens) ?? value_BlendMode(0, tokens))))
}

@MainActor @inline(never)
private func view688(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).blur(radius: (node.cgFloat(1) ?? 0), opaque: (node.bool(2) ?? false)))
}

@MainActor @inline(never)
private func view689(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).bold((node.bool(1) ?? true)))
}

@MainActor @inline(never)
private func view690(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).border((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), width: (node.cgFloat(2) ?? 1)))
}

@MainActor @inline(never)
private func view691(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).brightness((node.double(1) ?? 0)))
}

@MainActor @inline(never)
private func view692(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).buttonBorderShape((valueArgument_ButtonBorderShape(node.argumentValue(1), tokens) ?? value_ButtonBorderShape(0, tokens))))
}

@MainActor @inline(never)
private func view693(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).buttonRepeatBehavior((valueArgument_ButtonRepeatBehavior(node.argumentValue(1), tokens) ?? value_ButtonRepeatBehavior(0, tokens))))
}

@MainActor @inline(never)
private func view694(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).buttonSizing((valueArgument_ButtonSizing(node.argumentValue(1), tokens) ?? value_ButtonSizing(0, tokens))))
}

@MainActor @inline(never)
private func view695(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    switch node.int(1) ?? 0 {
#if os(macOS)
    case 1: return AnyView(renderView(node.view(0), tokens).buttonStyle(.accessoryBarAction))
#endif
    case 2: return AnyView(renderView(node.view(0), tokens).buttonStyle(.automatic))
    case 3: return AnyView(renderView(node.view(0), tokens).buttonStyle(.bordered))
    case 4: return AnyView(renderView(node.view(0), tokens).buttonStyle(.borderedProminent))
    case 5: return AnyView(renderView(node.view(0), tokens).buttonStyle(.borderless))
    case 6: return AnyView(renderView(node.view(0), tokens).buttonStyle(.glass))
    case 7: return AnyView(renderView(node.view(0), tokens).buttonStyle(.glassProminent))
#if os(macOS)
    case 8: return AnyView(renderView(node.view(0), tokens).buttonStyle(.link))
#endif
    case 9: return AnyView(renderView(node.view(0), tokens).buttonStyle(.plain))
#if os(macOS)
    case 0: return AnyView(renderView(node.view(0), tokens).buttonStyle(.accessoryBar))
#endif
    default: return AnyView(renderView(node.view(0), tokens).buttonStyle(.automatic))
    }
}

@MainActor @inline(never)
private func view696(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).chart3DCameraProjection((valueArgument_Chart3DCameraProjection(node.argumentValue(1), tokens) ?? .automatic)))
}

@MainActor @inline(never)
private func view698(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).chart3DPose((valueArgument_Chart3DPose(node.argumentValue(1), tokens) ?? value_Chart3DPose(0, tokens))))
}

@MainActor @inline(never)
private func view699(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).chartLegend((valueArgument_Visibility(node.argumentValue(1), tokens) ?? value_Visibility(0, tokens))))
}

@MainActor @inline(never)
private func view700(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).chartLegend(position: (valueArgument_AnnotationPosition(node.argumentValue(1), tokens) ?? .automatic), alignment: valueArgument_Alignment(node.argumentValue(2), tokens), spacing: node.cgFloat(3)))
}

@MainActor @inline(never)
private func view701(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).chartLegend(position: (valueArgument_AnnotationPosition(node.argumentValue(1), tokens) ?? .automatic), alignment: valueArgument_Alignment(node.argumentValue(2), tokens), spacing: node.cgFloat(3), content: { ChildViews(nodes: node.views(4), tokens: tokens) }))
}

@MainActor @inline(never)
private func view702(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).chartScrollableAxes((valueArgument_Axis_Set(node.argumentValue(1), tokens) ?? value_Axis_Set(0, tokens))))
}

@MainActor @inline(never)
private func view703(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).chartXAxis((valueArgument_Visibility(node.argumentValue(1), tokens) ?? value_Visibility(0, tokens))))
}

@MainActor @inline(never)
private func view705(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).chartXAxisLabel(position: (valueArgument_AnnotationPosition(node.argumentValue(2), tokens) ?? .automatic), alignment: valueArgument_Alignment(node.argumentValue(3), tokens), spacing: node.cgFloat(4), content: { isolatedText(node.key(1, tokens) ?? LocalizedStringKey("")) }))
}

@MainActor @inline(never)
private func view706(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).chartXAxisLabel((node.resource(1) ?? LocalizedStringResource(stringLiteral: "")), position: (valueArgument_AnnotationPosition(node.argumentValue(2), tokens) ?? .automatic), alignment: valueArgument_Alignment(node.argumentValue(3), tokens), spacing: node.cgFloat(4)))
}

@MainActor @inline(never)
private func view707(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).chartXAxisLabel((node.string(1) ?? ""), position: (valueArgument_AnnotationPosition(node.argumentValue(2), tokens) ?? .automatic), alignment: valueArgument_Alignment(node.argumentValue(3), tokens), spacing: node.cgFloat(4)))
}

@MainActor @inline(never)
private func view708(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).chartXAxisLabel(position: (valueArgument_AnnotationPosition(node.argumentValue(1), tokens) ?? .automatic), alignment: valueArgument_Alignment(node.argumentValue(2), tokens), spacing: node.cgFloat(3), content: { ChildViews(nodes: node.views(4), tokens: tokens) }))
}

@MainActor @inline(never)
private func view709(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).chartYAxis((valueArgument_Visibility(node.argumentValue(1), tokens) ?? value_Visibility(0, tokens))))
}

@MainActor @inline(never)
private func view711(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).chartYAxisLabel(position: (valueArgument_AnnotationPosition(node.argumentValue(2), tokens) ?? .automatic), alignment: valueArgument_Alignment(node.argumentValue(3), tokens), spacing: node.cgFloat(4), content: { isolatedText(node.key(1, tokens) ?? LocalizedStringKey("")) }))
}

@MainActor @inline(never)
private func view712(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).chartYAxisLabel((node.resource(1) ?? LocalizedStringResource(stringLiteral: "")), position: (valueArgument_AnnotationPosition(node.argumentValue(2), tokens) ?? .automatic), alignment: valueArgument_Alignment(node.argumentValue(3), tokens), spacing: node.cgFloat(4)))
}

@MainActor @inline(never)
private func view713(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).chartYAxisLabel((node.string(1) ?? ""), position: (valueArgument_AnnotationPosition(node.argumentValue(2), tokens) ?? .automatic), alignment: valueArgument_Alignment(node.argumentValue(3), tokens), spacing: node.cgFloat(4)))
}

@MainActor @inline(never)
private func view714(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).chartYAxisLabel(position: (valueArgument_AnnotationPosition(node.argumentValue(1), tokens) ?? .automatic), alignment: valueArgument_Alignment(node.argumentValue(2), tokens), spacing: node.cgFloat(3), content: { ChildViews(nodes: node.views(4), tokens: tokens) }))
}

@MainActor @inline(never)
private func view715(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).chartZAxis((valueArgument_Visibility(node.argumentValue(1), tokens) ?? value_Visibility(0, tokens))))
}

@MainActor @inline(never)
private func view717(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).clipShape(shapeArgument(node.view(1), tokens)))
}

@MainActor @inline(never)
private func view718(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).clipped(antialiased: (node.bool(1) ?? false)))
}

@MainActor @inline(never)
private func view719(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).colorInvert())
}

@MainActor @inline(never)
private func view720(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).colorMultiply((valueArgument_Color(node.argumentValue(1), tokens) ?? value_Color(0, tokens))))
}

@MainActor @inline(never)
private func view721(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).colorScheme((valueArgument_ColorScheme(node.argumentValue(1), tokens) ?? value_ColorScheme(0, tokens))))
}

@MainActor @inline(never)
private func view722(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).compositingGroup())
}

@MainActor @inline(never)
private func view723(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).containerCornerOffset((valueArgument_Edge_Set(node.argumentValue(1), tokens) ?? value_Edge_Set(0, tokens)), sizeToFit: (node.bool(2) ?? false)))
}

@MainActor @inline(never)
private func view724(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    let shape = node.view(1)
    switch shape.api {
    case 85:
        let concreteShape = shape85(shape, tokens)
        return AnyView(renderView(node.view(0), tokens).containerShape(concreteShape))
    case 86:
        let concreteShape = shape86(shape, tokens)
        return AnyView(renderView(node.view(0), tokens).containerShape(concreteShape))
    case 87:
        let concreteShape = shape87(shape, tokens)
        return AnyView(renderView(node.view(0), tokens).containerShape(concreteShape))
    case 88:
        let concreteShape = shape88(shape, tokens)
        return AnyView(renderView(node.view(0), tokens).containerShape(concreteShape))
    case 133:
        let concreteShape = shape133(shape, tokens)
        return AnyView(renderView(node.view(0), tokens).containerShape(concreteShape))
    case 134:
        let concreteShape = shape134(shape, tokens)
        return AnyView(renderView(node.view(0), tokens).containerShape(concreteShape))
    case 165:
        let concreteShape = shape165(shape, tokens)
        return AnyView(renderView(node.view(0), tokens).containerShape(concreteShape))
    case 166:
        let concreteShape = shape166(shape, tokens)
        return AnyView(renderView(node.view(0), tokens).containerShape(concreteShape))
    case 202:
        let concreteShape = shape202(shape, tokens)
        return AnyView(renderView(node.view(0), tokens).containerShape(concreteShape))
    case 203:
        let concreteShape = shape203(shape, tokens)
        return AnyView(renderView(node.view(0), tokens).containerShape(concreteShape))
    case 414:
        let concreteShape = shape414(shape, tokens)
        return AnyView(renderView(node.view(0), tokens).containerShape(concreteShape))
    case 415:
        let concreteShape = shape415(shape, tokens)
        return AnyView(renderView(node.view(0), tokens).containerShape(concreteShape))
    case 426:
        let concreteShape = shape426(shape, tokens)
        return AnyView(renderView(node.view(0), tokens).containerShape(concreteShape))
    case 428:
        let concreteShape = shape428(shape, tokens)
        return AnyView(renderView(node.view(0), tokens).containerShape(concreteShape))
    case 591:
        guard #available(macOS 27.0, iOS 27.0, *) else { return AnyView(EmptyView()) }
        let concreteShape = shape591(shape, tokens)
        return AnyView(renderView(node.view(0), tokens).containerShape(concreteShape))
    case 614:
        let concreteShape = shape614(shape, tokens)
        return AnyView(renderView(node.view(0), tokens).containerShape(concreteShape))
    case 616:
        let concreteShape = shape616(shape, tokens)
        return AnyView(renderView(node.view(0), tokens).containerShape(concreteShape))
    default: return AnyView(EmptyView())
    }
}

@MainActor @inline(never)
private func view725(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).contentMargins((node.cgFloat(1) ?? 0), for: (valueArgument_ContentMarginPlacement(node.argumentValue(2), tokens) ?? .automatic)))
}

@MainActor @inline(never)
private func view726(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).contentMargins((valueArgument_Edge_Set(node.argumentValue(1), tokens) ?? .all), node.cgFloat(2), for: (valueArgument_ContentMarginPlacement(node.argumentValue(3), tokens) ?? .automatic)))
}

@MainActor @inline(never)
private func view727(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).contentMargins((valueArgument_Edge_Set(node.argumentValue(1), tokens) ?? .all), (valueArgument_EdgeInsets(node.argumentValue(2), tokens) ?? EdgeInsets()), for: (valueArgument_ContentMarginPlacement(node.argumentValue(3), tokens) ?? .automatic)))
}

@available(macOS 27.1, iOS 27.1, *)
@MainActor @inline(never)
private func view728(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).contentMargins(for: (valueArgument_ContentMarginGuide(node.argumentValue(1), tokens) ?? value_ContentMarginGuide(0, tokens)), edges: (valueArgument_Edge_Set(node.argumentValue(2), tokens) ?? .all), alignment: valueArgument_Alignment(node.argumentValue(3), tokens)))
}

@MainActor @inline(never)
private func view729(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).contentShape(shapeArgument(node.view(1), tokens), eoFill: (node.bool(2) ?? false)))
}

@MainActor @inline(never)
private func view730(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).contentShape((valueArgument_ContentShapeKinds(node.argumentValue(1), tokens) ?? value_ContentShapeKinds(0, tokens)), shapeArgument(node.view(2), tokens), eoFill: (node.bool(3) ?? false)))
}

#if os(iOS)
@MainActor @inline(never)
private func view732(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).contentToolbar(for: (valueArgument_ContentToolbarPlacement(node.argumentValue(1), tokens) ?? value_ContentToolbarPlacement(0, tokens)), content: { ChildViews(nodes: node.views(2), tokens: tokens) }))
}
#endif

@MainActor @inline(never)
private func view733(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).contentTransition((valueArgument_ContentTransition(node.argumentValue(1), tokens) ?? value_ContentTransition(0, tokens))))
}

@MainActor @inline(never)
private func view736(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).contextMenu(menuItems: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view737(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).contextMenu(menuItems: { ChildViews(nodes: node.views(1), tokens: tokens) }, preview: { ChildViews(nodes: node.views(2), tokens: tokens) }))
}

@MainActor @inline(never)
private func view738(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).contrast((node.double(1) ?? 0)))
}

@MainActor @inline(never)
private func view739(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    switch node.int(1) ?? 0 {
    case 1: return AnyView(renderView(node.view(0), tokens).controlGroupStyle(.compactMenu))
    case 2: return AnyView(renderView(node.view(0), tokens).controlGroupStyle(.menu))
    case 3: return AnyView(renderView(node.view(0), tokens).controlGroupStyle(.navigation))
    case 4: return AnyView(renderView(node.view(0), tokens).controlGroupStyle(.palette))
    default: return AnyView(renderView(node.view(0), tokens).controlGroupStyle(.automatic))
    }
}

@MainActor @inline(never)
private func view741(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).controlSize((valueArgument_ControlSize(node.argumentValue(1), tokens) ?? value_ControlSize(0, tokens))))
}

@MainActor @inline(never)
private func view742(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).cornerRadius((node.cgFloat(1) ?? 0), antialiased: (node.bool(2) ?? true)))
}

@MainActor @inline(never)
private func view743(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    switch node.int(1) ?? 0 {
    case 1: return AnyView(renderView(node.view(0), tokens).datePickerStyle(.compact))
#if os(macOS)
    case 2: return AnyView(renderView(node.view(0), tokens).datePickerStyle(.field))
#endif
    case 3: return AnyView(renderView(node.view(0), tokens).datePickerStyle(.graphical))
#if os(macOS)
    case 4: return AnyView(renderView(node.view(0), tokens).datePickerStyle(.stepperField))
#endif
#if os(iOS)
    case 5: return AnyView(renderView(node.view(0), tokens).datePickerStyle(.wheel))
#endif
    default: return AnyView(renderView(node.view(0), tokens).datePickerStyle(.automatic))
    }
}

#if os(iOS)
@MainActor @inline(never)
private func view744(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).defaultAdaptableTabBarPlacement((valueArgument_AdaptableTabBarPlacement(node.argumentValue(1), tokens) ?? .automatic)))
}
#endif

#if os(iOS)
@MainActor @inline(never)
private func view746(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).defaultHoverEffect(valueArgument_HoverEffect(node.argumentValue(1), tokens)))
}
#endif

@MainActor @inline(never)
private func view747(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).defaultScrollAnchor(valueArgument_UnitPoint(node.argumentValue(1), tokens)))
}

@MainActor @inline(never)
private func view748(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).defaultScrollAnchor(valueArgument_UnitPoint(node.argumentValue(1), tokens), for: (valueArgument_ScrollAnchorRole(node.argumentValue(2), tokens) ?? value_ScrollAnchorRole(0, tokens))))
}

#if os(iOS)
@MainActor @inline(never)
private func view749(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).defersSystemGestures(on: (valueArgument_Edge_Set(node.argumentValue(1), tokens) ?? value_Edge_Set(0, tokens))))
}
#endif

@MainActor @inline(never)
private func view750(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).deleteDisabled((node.bool(1) ?? false)))
}

#if os(macOS)
@MainActor @inline(never)
private func view751(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).dialogSeverity((valueArgument_DialogSeverity(node.argumentValue(1), tokens) ?? value_DialogSeverity(0, tokens))))
}
#endif

@MainActor @inline(never)
private func view752(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).disableAutocorrection(node.bool(1)))
}

@MainActor @inline(never)
private func view753(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).disabled((node.bool(1) ?? false)))
}

@MainActor @inline(never)
private func view754(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    switch node.int(1) ?? 0 {
    default: return AnyView(renderView(node.view(0), tokens).disclosureGroupStyle(.automatic))
    }
}

#if os(iOS)
@available(iOS 27.0, *)
@MainActor @inline(never)
private func view755(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).documentLaunchSubtitle(isolatedText(node.key(1, tokens) ?? LocalizedStringKey(""))))
}
#endif

#if os(iOS)
@available(iOS 27.0, *)
@MainActor @inline(never)
private func view756(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).documentLaunchSubtitle((node.resource(1) ?? LocalizedStringResource(stringLiteral: ""))))
}
#endif

#if os(iOS)
@available(iOS 27.0, *)
@MainActor @inline(never)
private func view757(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).documentLaunchSubtitle((node.string(1) ?? "")))
}
#endif

#if os(iOS)
@available(iOS 27.0, *)
@MainActor @inline(never)
private func view759(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).documentLaunchTitle(isolatedText(node.key(1, tokens) ?? LocalizedStringKey(""))))
}
#endif

#if os(iOS)
@available(iOS 27.0, *)
@MainActor @inline(never)
private func view760(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).documentLaunchTitle((node.resource(1) ?? LocalizedStringResource(stringLiteral: ""))))
}
#endif

#if os(iOS)
@available(iOS 27.0, *)
@MainActor @inline(never)
private func view761(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).documentLaunchTitle((node.string(1) ?? "")))
}
#endif

#if os(macOS)
@MainActor @inline(never)
private func view763(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).dragPreviewsFormation((valueArgument_DragDropPreviewsFormation(node.argumentValue(1), tokens) ?? value_DragDropPreviewsFormation(0, tokens))))
}
#endif

@MainActor @inline(never)
private func view764(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).drawingGroup(opaque: (node.bool(1) ?? false), colorMode: (valueArgument_ColorRenderingMode(node.argumentValue(2), tokens) ?? .nonLinear)))
}

#if os(macOS)
@MainActor @inline(never)
private func view765(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).dropPreviewsFormation((valueArgument_DragDropPreviewsFormation(node.argumentValue(1), tokens) ?? value_DragDropPreviewsFormation(0, tokens))))
}
#endif

@MainActor @inline(never)
private func view767(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).dynamicTypeSize((valueArgument_DynamicTypeSize(node.argumentValue(1), tokens) ?? value_DynamicTypeSize(0, tokens))))
}

@MainActor @inline(never)
private func view768(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).edgesIgnoringSafeArea((valueArgument_Edge_Set(node.argumentValue(1), tokens) ?? value_Edge_Set(0, tokens))))
}

@MainActor @inline(never)
private func view769(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).fileDialogBrowserOptions((valueArgument_FileDialogBrowserOptions(node.argumentValue(1), tokens) ?? value_FileDialogBrowserOptions(0, tokens))))
}

@MainActor @inline(never)
private func view770(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).fileDialogConfirmationLabel(isolatedText(node.key(1, tokens) ?? LocalizedStringKey(""))))
}

@MainActor @inline(never)
private func view771(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).fileDialogConfirmationLabel((node.resource(1) ?? LocalizedStringResource(stringLiteral: ""))))
}

@MainActor @inline(never)
private func view772(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).fileDialogConfirmationLabel((node.string(1) ?? "")))
}

@MainActor @inline(never)
private func view774(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).fileDialogCustomizationID((node.string(1) ?? "")))
}

@MainActor @inline(never)
private func view775(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).fileDialogImportsUnresolvedAliases((node.bool(1) ?? false)))
}

@MainActor @inline(never)
private func view776(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).fileDialogMessage(isolatedText(node.key(1, tokens) ?? LocalizedStringKey(""))))
}

@MainActor @inline(never)
private func view777(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).fileDialogMessage((node.resource(1) ?? LocalizedStringResource(stringLiteral: ""))))
}

@MainActor @inline(never)
private func view778(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).fileDialogMessage((node.string(1) ?? "")))
}

@MainActor @inline(never)
private func view780(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).fileExporterFilenameLabel(isolatedText(node.key(1, tokens) ?? LocalizedStringKey(""))))
}

@MainActor @inline(never)
private func view781(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).fileExporterFilenameLabel((node.resource(1) ?? LocalizedStringResource(stringLiteral: ""))))
}

@MainActor @inline(never)
private func view782(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).fileExporterFilenameLabel((node.string(1) ?? "")))
}

@MainActor @inline(never)
private func view784(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).findDisabled((node.bool(1) ?? true)))
}

@MainActor @inline(never)
private func view785(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).fixedSize())
}

@MainActor @inline(never)
private func view786(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).fixedSize(horizontal: (node.bool(1) ?? false), vertical: (node.bool(2) ?? false)))
}

@MainActor @inline(never)
private func view787(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).flipsForRightToLeftLayoutDirection((node.bool(1) ?? false)))
}

@MainActor @inline(never)
private func view788(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).focusEffectDisabled((node.bool(1) ?? true)))
}

#if os(macOS)
@MainActor @inline(never)
private func view789(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).focusSection())
}
#endif

@MainActor @inline(never)
private func view790(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).focusable((node.bool(1) ?? true)))
}

@MainActor @inline(never)
private func view791(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).focusable((node.bool(1) ?? true), interactions: (valueArgument_FocusInteractions(node.argumentValue(2), tokens) ?? value_FocusInteractions(0, tokens))))
}

@MainActor @inline(never)
private func view792(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).font(valueArgument_Font(node.argumentValue(1), tokens)))
}

@MainActor @inline(never)
private func view793(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).fontDesign(valueArgument_Font_Design(node.argumentValue(1), tokens)))
}

@MainActor @inline(never)
private func view794(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).fontWeight(valueArgument_Font_Weight(node.argumentValue(1), tokens)))
}

@MainActor @inline(never)
private func view795(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).fontWidth(valueArgument_Font_Width(node.argumentValue(1), tokens)))
}

@MainActor @inline(never)
private func view796(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).foregroundColor(valueArgument_Color(node.argumentValue(1), tokens)))
}

@MainActor @inline(never)
private func view797(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).foregroundStyle((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens))))
}

@MainActor @inline(never)
private func view798(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).foregroundStyle((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), (valueArgument_AnyShapeStyleValue(node.argumentValue(2), tokens) ?? value_AnyShapeStyleValue(0, tokens))))
}

@MainActor @inline(never)
private func view799(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).foregroundStyle((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), (valueArgument_AnyShapeStyleValue(node.argumentValue(2), tokens) ?? value_AnyShapeStyleValue(0, tokens)), (valueArgument_AnyShapeStyleValue(node.argumentValue(3), tokens) ?? value_AnyShapeStyleValue(0, tokens))))
}

@MainActor @inline(never)
private func view800(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    switch node.int(1) ?? 0 {
    case 1: return AnyView(renderView(node.view(0), tokens).formStyle(.columns))
    case 2: return AnyView(renderView(node.view(0), tokens).formStyle(.grouped))
    default: return AnyView(renderView(node.view(0), tokens).formStyle(.automatic))
    }
}

@MainActor @inline(never)
private func view801(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).frame(minWidth: node.cgFloat(1), idealWidth: node.cgFloat(2), maxWidth: node.cgFloat(3), minHeight: node.cgFloat(4), idealHeight: node.cgFloat(5), maxHeight: node.cgFloat(6), alignment: (valueArgument_Alignment(node.argumentValue(7), tokens) ?? .center)))
}

@MainActor @inline(never)
private func view802(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).frame(width: node.cgFloat(1), height: node.cgFloat(2), alignment: (valueArgument_Alignment(node.argumentValue(3), tokens) ?? .center)))
}

@MainActor @inline(never)
private func view803(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    switch node.int(1) ?? 0 {
    case 1: return AnyView(renderView(node.view(0), tokens).gaugeStyle(.accessoryCircularCapacity))
    case 2: return AnyView(renderView(node.view(0), tokens).gaugeStyle(.accessoryLinear))
    case 3: return AnyView(renderView(node.view(0), tokens).gaugeStyle(.accessoryLinearCapacity))
    case 4: return AnyView(renderView(node.view(0), tokens).gaugeStyle(.automatic))
    case 5: return AnyView(renderView(node.view(0), tokens).gaugeStyle(.linearCapacity))
    default: return AnyView(renderView(node.view(0), tokens).gaugeStyle(.accessoryCircular))
    }
}

@MainActor @inline(never)
private func view804(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).geometryGroup())
}

@MainActor @inline(never)
private func view805(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).glassEffect((valueArgument_Glass(node.argumentValue(1), tokens) ?? .regular), in: shapeArgument(node.view(2), tokens)))
}

@MainActor @inline(never)
private func view806(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).glassEffectTransition((valueArgument_GlassEffectTransition(node.argumentValue(1), tokens) ?? value_GlassEffectTransition(0, tokens))))
}

@MainActor @inline(never)
private func view807(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).grayscale((node.double(1) ?? 0)))
}

@MainActor @inline(never)
private func view808(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).gridCellAnchor((valueArgument_UnitPoint(node.argumentValue(1), tokens) ?? value_UnitPoint(0, tokens))))
}

@MainActor @inline(never)
private func view809(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).gridCellUnsizedAxes((valueArgument_Axis_Set(node.argumentValue(1), tokens) ?? value_Axis_Set(0, tokens))))
}

@MainActor @inline(never)
private func view810(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).gridColumnAlignment((valueArgument_HorizontalAlignment(node.argumentValue(1), tokens) ?? value_HorizontalAlignment(0, tokens))))
}

@MainActor @inline(never)
private func view811(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    switch node.int(1) ?? 0 {
    default: return AnyView(renderView(node.view(0), tokens).groupBoxStyle(.automatic))
    }
}

@MainActor @inline(never)
private func view812(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).headerProminence((valueArgument_Prominence(node.argumentValue(1), tokens) ?? value_Prominence(0, tokens))))
}

@MainActor @inline(never)
private func view813(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).help(isolatedText(node.key(1, tokens) ?? LocalizedStringKey(""))))
}

@MainActor @inline(never)
private func view814(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).help((node.resource(1) ?? LocalizedStringResource(stringLiteral: ""))))
}

@MainActor @inline(never)
private func view815(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).help((node.string(1) ?? "")))
}

@MainActor @inline(never)
private func view817(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).hidden())
}

#if os(macOS)
@MainActor @inline(never)
private func view818(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).horizontalRadioGroupLayout())
}
#endif

#if os(iOS)
@MainActor @inline(never)
private func view819(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).hoverEffect(isEnabled: (node.bool(2) ?? true)))
}
#endif

#if os(iOS)
@MainActor @inline(never)
private func view820(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).hoverEffect((valueArgument_HoverEffect(node.argumentValue(1), tokens) ?? .automatic)))
}
#endif

#if os(iOS)
@MainActor @inline(never)
private func view821(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).hoverEffect((valueArgument_HoverEffect(node.argumentValue(1), tokens) ?? .automatic), isEnabled: (node.bool(2) ?? true)))
}
#endif

#if os(iOS)
@MainActor @inline(never)
private func view822(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).hoverEffectDisabled((node.bool(1) ?? true)))
}
#endif

@MainActor @inline(never)
private func view823(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).hueRotation((valueArgument_Angle(node.argumentValue(1), tokens) ?? value_Angle(0, tokens))))
}

@MainActor @inline(never)
private func view824(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).ignoresSafeArea((valueArgument_SafeAreaRegions(node.argumentValue(1), tokens) ?? .all), edges: (valueArgument_Edge_Set(node.argumentValue(2), tokens) ?? .all)))
}

@available(macOS 27.0, iOS 27.0, *)
@MainActor @inline(never)
private func view825(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).ignoresSafeArea((valueArgument_SafeAreaRegions(node.argumentValue(1), tokens) ?? .all), edges: (valueArgument_Edge_Set(node.argumentValue(2), tokens) ?? .all), alignment: valueArgument_Alignment(node.argumentValue(3), tokens)))
}

@MainActor @inline(never)
private func view826(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).imageScale((valueArgument_Image_Scale(node.argumentValue(1), tokens) ?? value_Image_Scale(0, tokens))))
}

#if os(iOS)
@MainActor @inline(never)
private func view827(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    switch node.int(1) ?? 0 {
    default: return AnyView(renderView(node.view(0), tokens).indexViewStyle(.page))
    }
}
#endif

@MainActor @inline(never)
private func view828(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).inspectorColumnWidth((node.cgFloat(1) ?? 0)))
}

@MainActor @inline(never)
private func view829(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).inspectorColumnWidth(min: node.cgFloat(1), ideal: (node.cgFloat(2) ?? 0), max: node.cgFloat(3)))
}

@MainActor @inline(never)
private func view830(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).interactionActivityTrackingTag((node.string(1) ?? "")))
}

#if os(iOS)
@MainActor @inline(never)
private func view831(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).interactiveDismissDisabled((node.bool(1) ?? true)))
}
#endif

@MainActor @inline(never)
private func view832(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).invalidatableContent((node.bool(1) ?? true)))
}

@MainActor @inline(never)
private func view833(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).italic((node.bool(1) ?? true)))
}

@MainActor @inline(never)
private func view834(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).kerning((node.cgFloat(1) ?? 0)))
}

@MainActor @inline(never)
private func view835(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).labelIconToTitleSpacing((node.cgFloat(1) ?? 0)))
}

@MainActor @inline(never)
private func view836(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).labelReservedIconWidth((node.cgFloat(1) ?? 0)))
}

@MainActor @inline(never)
private func view837(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    switch node.int(1) ?? 0 {
    case 1: return AnyView(renderView(node.view(0), tokens).labelStyle(.iconOnly))
    case 2: return AnyView(renderView(node.view(0), tokens).labelStyle(.titleAndIcon))
    case 3: return AnyView(renderView(node.view(0), tokens).labelStyle(.titleOnly))
    default: return AnyView(renderView(node.view(0), tokens).labelStyle(.automatic))
    }
}

@MainActor @inline(never)
private func view838(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    switch node.int(1) ?? 0 {
    default: return AnyView(renderView(node.view(0), tokens).labeledContentStyle(.automatic))
    }
}

@MainActor @inline(never)
private func view839(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).labelsHidden())
}

@MainActor @inline(never)
private func view840(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).labelsVisibility((valueArgument_Visibility(node.argumentValue(1), tokens) ?? value_Visibility(0, tokens))))
}

@MainActor @inline(never)
private func view841(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).layoutDirectionBehavior((valueArgument_LayoutDirectionBehavior(node.argumentValue(1), tokens) ?? value_LayoutDirectionBehavior(0, tokens))))
}

@MainActor @inline(never)
private func view842(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).layoutPriority((node.double(1) ?? 0)))
}

@MainActor @inline(never)
private func view843(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).lineLimit(cappedLineLimit((node.int(1) ?? 0)), reservesSpace: (node.bool(2) ?? false)))
}

@MainActor @inline(never)
private func view844(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).lineLimit(node.int(1)))
}

@MainActor @inline(never)
private func view845(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).lineLimit(cappedLineLimit((node.intRange(1) ?? 0...1))))
}

@MainActor @inline(never)
private func view847(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).lineSpacing((node.cgFloat(1) ?? 0)))
}

@MainActor @inline(never)
private func view848(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).listItemTint(valueArgument_Color(node.argumentValue(1), tokens)))
}

@MainActor @inline(never)
private func view849(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).listItemTint(valueArgument_ListItemTint(node.argumentValue(1), tokens)))
}

@MainActor @inline(never)
private func view850(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).listRowBackground(renderView(node.view(1), tokens)))
}

@MainActor @inline(never)
private func view851(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).listRowInsets((valueArgument_Edge_Set(node.argumentValue(1), tokens) ?? .all), node.cgFloat(2)))
}

@MainActor @inline(never)
private func view852(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).listRowInsets(valueArgument_EdgeInsets(node.argumentValue(1), tokens)))
}

@MainActor @inline(never)
private func view853(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).listRowSeparator((valueArgument_Visibility(node.argumentValue(1), tokens) ?? value_Visibility(0, tokens)), edges: (valueArgument_VerticalEdge_Set(node.argumentValue(2), tokens) ?? .all)))
}

@MainActor @inline(never)
private func view854(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).listRowSeparatorTint(valueArgument_Color(node.argumentValue(1), tokens), edges: (valueArgument_VerticalEdge_Set(node.argumentValue(2), tokens) ?? .all)))
}

#if os(iOS)
@MainActor @inline(never)
private func view855(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).listRowSpacing(node.cgFloat(1)))
}
#endif

#if os(iOS)
@MainActor @inline(never)
private func view856(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).listSectionIndexVisibility((valueArgument_Visibility(node.argumentValue(1), tokens) ?? value_Visibility(0, tokens))))
}
#endif

#if os(iOS)
@MainActor @inline(never)
private func view857(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).listSectionMargins((valueArgument_Edge_Set(node.argumentValue(1), tokens) ?? .all), node.cgFloat(2)))
}
#endif

@MainActor @inline(never)
private func view858(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).listSectionSeparator((valueArgument_Visibility(node.argumentValue(1), tokens) ?? value_Visibility(0, tokens)), edges: (valueArgument_VerticalEdge_Set(node.argumentValue(2), tokens) ?? .all)))
}

@MainActor @inline(never)
private func view859(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).listSectionSeparatorTint(valueArgument_Color(node.argumentValue(1), tokens), edges: (valueArgument_VerticalEdge_Set(node.argumentValue(2), tokens) ?? .all)))
}

#if os(iOS)
@MainActor @inline(never)
private func view860(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).listSectionSpacing((node.cgFloat(1) ?? 0)))
}
#endif

#if os(iOS)
@MainActor @inline(never)
private func view861(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).listSectionSpacing((valueArgument_ListSectionSpacing(node.argumentValue(1), tokens) ?? value_ListSectionSpacing(0, tokens))))
}
#endif

@MainActor @inline(never)
private func view862(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    switch node.int(1) ?? 0 {
#if os(macOS)
    case 1: return AnyView(renderView(node.view(0), tokens).listStyle(.bordered))
#endif
#if os(iOS)
    case 2: return AnyView(renderView(node.view(0), tokens).listStyle(.grouped))
#endif
    case 3: return AnyView(renderView(node.view(0), tokens).listStyle(.inset))
#if os(iOS)
    case 4: return AnyView(renderView(node.view(0), tokens).listStyle(.insetGrouped))
#endif
    case 5: return AnyView(renderView(node.view(0), tokens).listStyle(.plain))
    case 6: return AnyView(renderView(node.view(0), tokens).listStyle(.sidebar))
    default: return AnyView(renderView(node.view(0), tokens).listStyle(.automatic))
    }
}

@MainActor @inline(never)
private func view863(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).luminanceToAlpha())
}

@MainActor @inline(never)
private func view864(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).mask(renderView(node.view(1), tokens)))
}

@MainActor @inline(never)
private func view865(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).mask(alignment: (valueArgument_Alignment(node.argumentValue(1), tokens) ?? .center), { ChildViews(nodes: node.views(2), tokens: tokens) }))
}

@MainActor @inline(never)
private func view866(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).materialActiveAppearance((valueArgument_MaterialActiveAppearance(node.argumentValue(1), tokens) ?? value_MaterialActiveAppearance(0, tokens))))
}

@MainActor @inline(never)
private func view867(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).menuActionDismissBehavior((valueArgument_MenuActionDismissBehavior(node.argumentValue(1), tokens) ?? value_MenuActionDismissBehavior(0, tokens))))
}

@MainActor @inline(never)
private func view868(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).menuIndicator((valueArgument_Visibility(node.argumentValue(1), tokens) ?? value_Visibility(0, tokens))))
}

@MainActor @inline(never)
private func view869(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).menuOrder((valueArgument_MenuOrder(node.argumentValue(1), tokens) ?? value_MenuOrder(0, tokens))))
}

@MainActor @inline(never)
private func view870(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    switch node.int(1) ?? 0 {
#if os(macOS)
    case 1: return AnyView(renderView(node.view(0), tokens).menuStyle(.borderedButton))
#endif
    case 2: return AnyView(renderView(node.view(0), tokens).menuStyle(.borderlessButton))
    case 3: return AnyView(renderView(node.view(0), tokens).menuStyle(.button))
    default: return AnyView(renderView(node.view(0), tokens).menuStyle(.automatic))
    }
}

@MainActor @inline(never)
private func view871(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).minimumScaleFactor((node.cgFloat(1) ?? 0)))
}

#if os(macOS)
@MainActor @inline(never)
private func view872(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).modifierKeyAlternate((valueArgument_EventModifiers(node.argumentValue(1), tokens) ?? value_EventModifiers(0, tokens)), { ChildViews(nodes: node.views(2), tokens: tokens) }))
}
#endif

@MainActor @inline(never)
private func view873(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).monospaced((node.bool(1) ?? true)))
}

@MainActor @inline(never)
private func view874(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).monospacedDigit())
}

@MainActor @inline(never)
private func view875(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).moveDisabled((node.bool(1) ?? false)))
}

@MainActor @inline(never)
private func view876(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).multilineTextAlignment((valueArgument_TextAlignment(node.argumentValue(1), tokens) ?? value_TextAlignment(0, tokens))))
}

@MainActor @inline(never)
private func view877(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).multilineTextAlignment(strategy: (valueArgument_Text_AlignmentStrategy(node.argumentValue(1), tokens) ?? value_Text_AlignmentStrategy(0, tokens))))
}

#if os(iOS)
@MainActor @inline(never)
private func view878(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).navigationBarBackButtonHidden((node.bool(1) ?? true)))
}
#endif

#if os(iOS)
@MainActor @inline(never)
private func view879(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).navigationBarTitleDisplayMode((valueArgument_NavigationBarItem_TitleDisplayMode(node.argumentValue(1), tokens) ?? value_NavigationBarItem_TitleDisplayMode(0, tokens))))
}
#endif

@MainActor @inline(never)
private func view880(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).navigationLinkIndicatorVisibility((valueArgument_Visibility(node.argumentValue(1), tokens) ?? value_Visibility(0, tokens))))
}

@MainActor @inline(never)
private func view882(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).offset(x: (node.cgFloat(1) ?? 0), y: (node.cgFloat(2) ?? 0)))
}

@MainActor @inline(never)
private func view883(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).onAppear(perform: { tokens.performUnattended(node.action(1)) }))
}

@MainActor @inline(never)
private func view884(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).onDisappear(perform: { tokens.performUnattended(node.action(1)) }))
}

@available(macOS 27.0, iOS 27.0, *)
@MainActor @inline(never)
private func view885(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).onLongPressGesture(minimumDuration: (node.double(1) ?? 0.5), maximumDistance: (node.cgFloat(2) ?? 10), inputKinds: (valueArgument_GestureInputKinds(node.argumentValue(3), tokens) ?? .all), perform: { tokens.perform(node.action(4)) }))
}

@MainActor @inline(never)
private func view886(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).onLongPressGesture(minimumDuration: (node.double(1) ?? 0.5), maximumDistance: (node.cgFloat(2) ?? 10), perform: { tokens.perform(node.action(3)) }))
}

@MainActor @inline(never)
private func view887(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).onLongPressGesture(minimumDuration: (node.double(1) ?? 0.5), maximumDistance: (node.cgFloat(2) ?? 10), perform: { tokens.perform(node.action(4)) }))
}

@MainActor @inline(never)
private func view888(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).onSubmit(of: (valueArgument_SubmitTriggers(node.argumentValue(1), tokens) ?? .text), { tokens.perform(node.action(2)) }))
}

@MainActor @inline(never)
private func view892(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).onTapGesture(count: (node.int(1) ?? 1), perform: { tokens.perform(node.action(2)) }))
}

@MainActor @inline(never)
private func view893(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).opacity((node.double(1) ?? 0)))
}

@MainActor @inline(never)
private func view894(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).overlay((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), ignoresSafeAreaEdges: (valueArgument_Edge_Set(node.argumentValue(2), tokens) ?? .all)))
}

@MainActor @inline(never)
private func view895(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).overlay((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), in: shapeArgument(node.view(2), tokens)))
}

@MainActor @inline(never)
private func view896(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).overlay(renderView(node.view(1), tokens), alignment: (valueArgument_Alignment(node.argumentValue(2), tokens) ?? .center)))
}

@MainActor @inline(never)
private func view897(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).overlay(alignment: (valueArgument_Alignment(node.argumentValue(1), tokens) ?? .center), content: { ChildViews(nodes: node.views(2), tokens: tokens) }))
}

@available(macOS 27.1, iOS 27.1, *)
@MainActor @inline(never)
private func view898(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).overlayArrangementEdge(valueArgument_HorizontalEdge(node.argumentValue(1), tokens)))
}

@available(macOS 27.1, iOS 27.1, *)
@MainActor @inline(never)
private func view899(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).overlayArrangementEdge(valueArgument_VerticalEdge(node.argumentValue(1), tokens)))
}

@MainActor @inline(never)
private func view900(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).padding((node.cgFloat(1) ?? 0)))
}

@MainActor @inline(never)
private func view901(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).padding((valueArgument_Edge_Set(node.argumentValue(1), tokens) ?? .all), node.cgFloat(2)))
}

@MainActor @inline(never)
private func view902(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).padding((valueArgument_EdgeInsets(node.argumentValue(1), tokens) ?? EdgeInsets())))
}

@MainActor @inline(never)
private func view903(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).paletteSelectionEffect((valueArgument_PaletteSelectionEffect(node.argumentValue(1), tokens) ?? value_PaletteSelectionEffect(0, tokens))))
}

@MainActor @inline(never)
private func view904(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    switch node.int(1) ?? 0 {
    case 1: return AnyView(renderView(node.view(0), tokens).pickerStyle(.inline))
    case 2: return AnyView(renderView(node.view(0), tokens).pickerStyle(.menu))
#if os(iOS)
    case 3: return AnyView(renderView(node.view(0), tokens).pickerStyle(.navigationLink))
#endif
    case 4: return AnyView(renderView(node.view(0), tokens).pickerStyle(.palette))
#if os(macOS)
    case 5: return AnyView(renderView(node.view(0), tokens).pickerStyle(.radioGroup))
#endif
    case 6: return AnyView(renderView(node.view(0), tokens).pickerStyle(.segmented))
    case 7: if #available(macOS 27.0, iOS 27.0, *) { return AnyView(renderView(node.view(0), tokens).pickerStyle(.tabs)) } else { return AnyView(renderView(node.view(0), tokens).pickerStyle(.automatic)) }
#if os(iOS)
    case 8: return AnyView(renderView(node.view(0), tokens).pickerStyle(.wheel))
#endif
    default: return AnyView(renderView(node.view(0), tokens).pickerStyle(.automatic))
    }
}

#if os(macOS)
@MainActor @inline(never)
private func view905(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).pointerStyle(valueArgument_PointerStyle(node.argumentValue(1), tokens)))
}
#endif

@MainActor @inline(never)
private func view907(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).position(x: (node.cgFloat(1) ?? 0), y: (node.cgFloat(2) ?? 0)))
}

#if os(iOS)
@MainActor @inline(never)
private func view908(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).presentationCornerRadius(node.cgFloat(1)))
}
#endif

#if os(iOS)
@MainActor @inline(never)
private func view909(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).presentationDetents((node.values(1, tokens, valueArgument_PresentationDetent).map { Set($0) } ?? [])))
}
#endif

#if os(iOS)
@MainActor @inline(never)
private func view911(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).presentationDragIndicator((valueArgument_Visibility(node.argumentValue(1), tokens) ?? value_Visibility(0, tokens))))
}
#endif

@MainActor @inline(never)
private func view912(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).privacySensitive((node.bool(1) ?? true)))
}

@MainActor @inline(never)
private func view913(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    switch node.int(1) ?? 0 {
    case 1: return AnyView(renderView(node.view(0), tokens).progressViewStyle(.circular))
    case 2: return AnyView(renderView(node.view(0), tokens).progressViewStyle(.linear))
    default: return AnyView(renderView(node.view(0), tokens).progressViewStyle(.automatic))
    }
}

@MainActor @inline(never)
private func view914(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).redacted(reason: (valueArgument_RedactionReasons(node.argumentValue(1), tokens) ?? value_RedactionReasons(0, tokens))))
}

@MainActor @inline(never)
private func view915(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).replaceDisabled((node.bool(1) ?? true)))
}

@MainActor @inline(never)
private func view916(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).rotation3DEffect((valueArgument_Angle(node.argumentValue(1), tokens) ?? value_Angle(0, tokens)), axis: (node.axis(2) ?? (x: 0, y: 0, z: 1)), anchor: (valueArgument_UnitPoint(node.argumentValue(3), tokens) ?? .center), anchorZ: (node.cgFloat(4) ?? 0), perspective: (node.cgFloat(5) ?? 1)))
}

@MainActor @inline(never)
private func view917(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).rotationEffect((valueArgument_Angle(node.argumentValue(1), tokens) ?? value_Angle(0, tokens)), anchor: (valueArgument_UnitPoint(node.argumentValue(2), tokens) ?? .center)))
}

@MainActor @inline(never)
private func view918(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).safeAreaInset(edge: (valueArgument_HorizontalEdge(node.argumentValue(1), tokens) ?? value_HorizontalEdge(0, tokens)), alignment: (valueArgument_VerticalAlignment(node.argumentValue(2), tokens) ?? .center), spacing: node.cgFloat(3), content: { ChildViews(nodes: node.views(4), tokens: tokens) }))
}

@MainActor @inline(never)
private func view919(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).safeAreaInset(edge: (valueArgument_VerticalEdge(node.argumentValue(1), tokens) ?? value_VerticalEdge(0, tokens)), alignment: (valueArgument_HorizontalAlignment(node.argumentValue(2), tokens) ?? .center), spacing: node.cgFloat(3), content: { ChildViews(nodes: node.views(4), tokens: tokens) }))
}

@MainActor @inline(never)
private func view920(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).safeAreaPadding((node.cgFloat(1) ?? 0)))
}

@MainActor @inline(never)
private func view921(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).safeAreaPadding((valueArgument_Edge_Set(node.argumentValue(1), tokens) ?? .all), node.cgFloat(2)))
}

@MainActor @inline(never)
private func view922(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).safeAreaPadding((valueArgument_EdgeInsets(node.argumentValue(1), tokens) ?? EdgeInsets())))
}

@MainActor @inline(never)
private func view923(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).saturation((node.double(1) ?? 0)))
}

@MainActor @inline(never)
private func view924(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).scaleEffect((node.cgFloat(1) ?? 0), anchor: (valueArgument_UnitPoint(node.argumentValue(2), tokens) ?? .center)))
}

@MainActor @inline(never)
private func view926(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).scaleEffect(x: (node.cgFloat(1) ?? 1.0), y: (node.cgFloat(2) ?? 1.0), anchor: (valueArgument_UnitPoint(node.argumentValue(3), tokens) ?? .center)))
}

@MainActor @inline(never)
private func view927(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).scaledToFill())
}

@MainActor @inline(never)
private func view928(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).scaledToFit())
}

@MainActor @inline(never)
private func view929(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).scenePadding((valueArgument_Edge_Set(node.argumentValue(1), tokens) ?? .all)))
}

@MainActor @inline(never)
private func view930(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).scenePadding((valueArgument_ScenePadding(node.argumentValue(1), tokens) ?? value_ScenePadding(0, tokens)), edges: (valueArgument_Edge_Set(node.argumentValue(2), tokens) ?? .all)))
}

@MainActor @inline(never)
private func view931(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).scrollBounceBehavior((valueArgument_ScrollBounceBehavior(node.argumentValue(1), tokens) ?? value_ScrollBounceBehavior(0, tokens)), axes: (valueArgument_Axis_Set(node.argumentValue(2), tokens) ?? [.vertical])))
}

@MainActor @inline(never)
private func view932(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).scrollClipDisabled((node.bool(1) ?? true)))
}

@MainActor @inline(never)
private func view933(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).scrollContentBackground((valueArgument_Visibility(node.argumentValue(1), tokens) ?? value_Visibility(0, tokens))))
}

@MainActor @inline(never)
private func view934(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).scrollDisabled((node.bool(1) ?? false)))
}

@MainActor @inline(never)
private func view935(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).scrollDismissesKeyboard((valueArgument_ScrollDismissesKeyboardMode(node.argumentValue(1), tokens) ?? value_ScrollDismissesKeyboardMode(0, tokens))))
}

@MainActor @inline(never)
private func view936(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).scrollEdgeEffectHidden((node.bool(1) ?? true), for: (valueArgument_Edge_Set(node.argumentValue(2), tokens) ?? .all)))
}

@MainActor @inline(never)
private func view937(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).scrollEdgeEffectStyle(valueArgument_ScrollEdgeEffectStyle(node.argumentValue(1), tokens), for: (valueArgument_Edge_Set(node.argumentValue(2), tokens) ?? value_Edge_Set(0, tokens))))
}

@MainActor @inline(never)
private func view938(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).scrollIndicators((valueArgument_ScrollIndicatorVisibility(node.argumentValue(1), tokens) ?? value_ScrollIndicatorVisibility(0, tokens)), axes: (valueArgument_Axis_Set(node.argumentValue(2), tokens) ?? [.vertical, .horizontal])))
}

@MainActor @inline(never)
private func view939(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).scrollIndicatorsFlash(onAppear: (node.bool(1) ?? false)))
}

@MainActor @inline(never)
private func view941(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).scrollTargetLayout(isEnabled: (node.bool(1) ?? true)))
}

@MainActor @inline(never)
private func view942(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).searchCompletion((node.string(1) ?? "")))
}

#if os(iOS)
@MainActor @inline(never)
private func view944(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).searchDictationBehavior((valueArgument_TextInputDictationBehavior(node.argumentValue(1), tokens) ?? value_TextInputDictationBehavior(0, tokens))))
}
#endif

@MainActor @inline(never)
private func view945(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).sectionActions(content: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view946(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).sectionIndexLabel(node.string(1)))
}

@MainActor @inline(never)
private func view948(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).selectionDisabled((node.bool(1) ?? true)))
}

@MainActor @inline(never)
private func view949(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).shadow(color: (valueArgument_Color(node.argumentValue(1), tokens) ?? Color(.sRGBLinear, white: 0, opacity: 0.33)), radius: (node.cgFloat(2) ?? 0), x: (node.cgFloat(3) ?? 0), y: (node.cgFloat(4) ?? 0)))
}

@MainActor @inline(never)
private func view950(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).sliderThumbVisibility((valueArgument_Visibility(node.argumentValue(1), tokens) ?? value_Visibility(0, tokens))))
}

@MainActor @inline(never)
private func view951(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).speechAdjustedPitch((node.double(1) ?? 0)))
}

@MainActor @inline(never)
private func view952(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).speechAlwaysIncludesPunctuation((node.bool(1) ?? true)))
}

@MainActor @inline(never)
private func view953(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).speechAnnouncementsQueued((node.bool(1) ?? true)))
}

@MainActor @inline(never)
private func view954(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).speechSpellsOutCharacters((node.bool(1) ?? true)))
}

@available(macOS 27.1, iOS 27.1, *)
@MainActor @inline(never)
private func view955(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).splitArrangementFixedLayoutSize(horizontal: (node.bool(1) ?? true), vertical: (node.bool(2) ?? true)))
}

@available(macOS 27.1, iOS 27.1, *)
@MainActor @inline(never)
private func view956(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).splitArrangementLayoutRatio(node.cgFloat(1)))
}

@available(macOS 27.1, iOS 27.1, *)
@MainActor @inline(never)
private func view957(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).splitArrangementLayoutRatio(minHorizontal: node.cgFloat(1), idealHorizontal: node.cgFloat(2), maxHorizontal: node.cgFloat(3), minVertical: node.cgFloat(4), idealVertical: node.cgFloat(5), maxVertical: node.cgFloat(6)))
}

@available(macOS 27.1, iOS 27.1, *)
@MainActor @inline(never)
private func view958(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).splitArrangementLayoutSize(minWidth: node.cgFloat(1), idealWidth: node.cgFloat(2), maxWidth: node.cgFloat(3), minHeight: node.cgFloat(4), idealHeight: node.cgFloat(5), maxHeight: node.cgFloat(6)))
}

@MainActor @inline(never)
private func view959(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).springLoadingBehavior((valueArgument_SpringLoadingBehavior(node.argumentValue(1), tokens) ?? value_SpringLoadingBehavior(0, tokens))))
}

#if os(iOS)
@MainActor @inline(never)
private func view960(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).statusBar(hidden: (node.bool(1) ?? false)))
}
#endif

#if os(iOS)
@MainActor @inline(never)
private func view961(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).statusBarHidden((node.bool(1) ?? true)))
}
#endif

@MainActor @inline(never)
private func view962(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).strikethrough((node.bool(1) ?? true), pattern: (valueArgument_Text_LineStyle_Pattern(node.argumentValue(2), tokens) ?? .solid), color: valueArgument_Color(node.argumentValue(3), tokens)))
}

@MainActor @inline(never)
private func view963(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).submitLabel((valueArgument_SubmitLabel(node.argumentValue(1), tokens) ?? value_SubmitLabel(0, tokens))))
}

@MainActor @inline(never)
private func view964(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).submitScope((node.bool(1) ?? true)))
}

@MainActor @inline(never)
private func view966(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).swipeActions(edge: (valueArgument_HorizontalEdge(node.argumentValue(1), tokens) ?? .trailing), allowsFullSwipe: (node.bool(2) ?? true), content: { ChildViews(nodes: node.views(3), tokens: tokens) }))
}

@available(macOS 27.0, iOS 27.0, *)
@MainActor @inline(never)
private func view967(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).swipeActionsContainer())
}

@MainActor @inline(never)
private func view968(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).symbolColorRenderingMode(valueArgument_SymbolColorRenderingMode(node.argumentValue(1), tokens)))
}

@MainActor @inline(never)
private func view969(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).symbolEffectsRemoved((node.bool(1) ?? true)))
}

@MainActor @inline(never)
private func view970(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).symbolRenderingMode(valueArgument_SymbolRenderingMode(node.argumentValue(1), tokens)))
}

@MainActor @inline(never)
private func view971(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).symbolVariableValueMode(valueArgument_SymbolVariableValueMode(node.argumentValue(1), tokens)))
}

@MainActor @inline(never)
private func view972(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).symbolVariant((valueArgument_SymbolVariants(node.argumentValue(1), tokens) ?? value_SymbolVariants(0, tokens))))
}

@MainActor @inline(never)
private func view973(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).tabItem({ ChildViews(nodes: node.views(1), tokens: tokens) }))
}

#if os(iOS)
@MainActor @inline(never)
private func view974(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).tabViewBottomAccessory(content: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}
#endif

#if os(iOS)
@available(iOS 26.1, *)
@MainActor @inline(never)
private func view975(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).tabViewBottomAccessory(isEnabled: (node.bool(1) ?? false), content: { ChildViews(nodes: node.views(2), tokens: tokens) }))
}
#endif

#if os(iOS)
@MainActor @inline(never)
private func view976(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    switch node.int(1) ?? 0 {
    case 1: return AnyView(renderView(node.view(0), tokens).tabViewStyle(.page))
    case 2: return AnyView(renderView(node.view(0), tokens).tabViewStyle(.sidebarAdaptable))
    case 3: return AnyView(renderView(node.view(0), tokens).tabViewStyle(.tabBarOnly))
    default: return AnyView(renderView(node.view(0), tokens).tabViewStyle(.automatic))
    }
}
#endif

@MainActor @inline(never)
private func view977(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).tableColumnHeaders((valueArgument_Visibility(node.argumentValue(1), tokens) ?? value_Visibility(0, tokens))))
}

@MainActor @inline(never)
private func view978(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    switch node.int(1) ?? 0 {
#if os(macOS)
    case 1: return AnyView(renderView(node.view(0), tokens).tableStyle(.bordered))
#endif
    case 2: return AnyView(renderView(node.view(0), tokens).tableStyle(.inset))
    default: return AnyView(renderView(node.view(0), tokens).tableStyle(.automatic))
    }
}

@MainActor @inline(never)
private func view979(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).textCase(valueArgument_Text_Case(node.argumentValue(1), tokens)))
}

@MainActor @inline(never)
private func view980(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    switch node.int(1) ?? 0 {
    case 1: if #available(macOS 27.0, iOS 27.0, *) { return AnyView(renderView(node.view(0), tokens).textFieldStyle(.bordered)) } else { return AnyView(renderView(node.view(0), tokens).textFieldStyle(.automatic)) }
    case 2: return AnyView(renderView(node.view(0), tokens).textFieldStyle(.plain))
    case 3: return AnyView(renderView(node.view(0), tokens).textFieldStyle(.roundedBorder))
#if os(macOS)
    case 4: return AnyView(renderView(node.view(0), tokens).textFieldStyle(.squareBorder))
#endif
    default: return AnyView(renderView(node.view(0), tokens).textFieldStyle(.automatic))
    }
}

#if os(iOS)
@MainActor @inline(never)
private func view981(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).textInputAutocapitalization(valueArgument_TextInputAutocapitalization(node.argumentValue(1), tokens)))
}
#endif

@available(macOS 27.0, iOS 27.0, *)
@MainActor @inline(never)
private func view982(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).textInputBorderShape((valueArgument_TextInputBorderShape(node.argumentValue(1), tokens) ?? value_TextInputBorderShape(0, tokens))))
}

#if os(macOS)
@MainActor @inline(never)
private func view983(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).textInputCompletion((node.string(1) ?? "")))
}
#endif

@MainActor @inline(never)
private func view984(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).textInputFormattingControlVisibility((valueArgument_Visibility(node.argumentValue(1), tokens) ?? value_Visibility(0, tokens)), for: (valueArgument_TextInputFormattingControlPlacement_Set(node.argumentValue(2), tokens) ?? value_TextInputFormattingControlPlacement_Set(0, tokens))))
}

#if os(macOS)
@MainActor @inline(never)
private func view987(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).textInputSuggestions({ ChildViews(nodes: node.views(1), tokens: tokens) }))
}
#endif

@MainActor @inline(never)
private func view988(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).textScale((valueArgument_Text_Scale(node.argumentValue(1), tokens) ?? value_Text_Scale(0, tokens)), isEnabled: (node.bool(2) ?? true)))
}

@MainActor @inline(never)
private func view989(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).textSelectionAffinity((valueArgument_TextSelectionAffinity(node.argumentValue(1), tokens) ?? value_TextSelectionAffinity(0, tokens))))
}

@MainActor @inline(never)
private func view990(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).tint(valueArgument_Color(node.argumentValue(1), tokens)))
}

@MainActor @inline(never)
private func view991(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).tint(valueArgument_ColorStyleValue(node.argumentValue(1), tokens)))
}

@MainActor @inline(never)
private func view992(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    switch node.int(1) ?? 0 {
    case 1: return AnyView(renderView(node.view(0), tokens).toggleStyle(.button))
#if os(macOS)
    case 2: return AnyView(renderView(node.view(0), tokens).toggleStyle(.checkbox))
#endif
    case 3: return AnyView(renderView(node.view(0), tokens).toggleStyle(.`switch`))
    default: return AnyView(renderView(node.view(0), tokens).toggleStyle(.automatic))
    }
}

@MainActor @inline(never)
private func view993(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).tracking((node.cgFloat(1) ?? 0)))
}

@MainActor @inline(never)
private func view995(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).transition((valueArgument_AnyTransition(node.argumentValue(1), tokens) ?? value_AnyTransition(0, tokens))))
}

@MainActor @inline(never)
private func view996(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).truncationMode((valueArgument_Text_TruncationMode(node.argumentValue(1), tokens) ?? value_Text_TruncationMode(0, tokens))))
}

@MainActor @inline(never)
private func view997(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).typeSelectEquivalent(isolatedText(node.key(1, tokens) ?? LocalizedStringKey(""))))
}

@MainActor @inline(never)
private func view998(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).typeSelectEquivalent((node.resource(1) ?? LocalizedStringResource(stringLiteral: ""))))
}

@MainActor @inline(never)
private func view999(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).typeSelectEquivalent((node.string(1) ?? "")))
}

@MainActor @inline(never)
private func view1002(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).typesettingLanguage((valueArgument_TypesettingLanguage(node.argumentValue(1), tokens) ?? value_TypesettingLanguage(0, tokens)), isEnabled: (node.bool(2) ?? true)))
}

@MainActor @inline(never)
private func view1003(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).underline((node.bool(1) ?? true), pattern: (valueArgument_Text_LineStyle_Pattern(node.argumentValue(2), tokens) ?? .solid), color: valueArgument_Color(node.argumentValue(3), tokens)))
}

@MainActor @inline(never)
private func view1004(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).unredacted())
}

@MainActor @inline(never)
private func view1005(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).writingDirection(strategy: (valueArgument_Text_WritingDirectionStrategy(node.argumentValue(1), tokens) ?? value_Text_WritingDirectionStrategy(0, tokens))))
}

@MainActor @inline(never)
private func view1006(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).writingToolsAffordanceVisibility((valueArgument_Visibility(node.argumentValue(1), tokens) ?? value_Visibility(0, tokens))))
}

@MainActor @inline(never)
private func view1007(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).writingToolsBehavior((valueArgument_WritingToolsBehavior(node.argumentValue(1), tokens) ?? value_WritingToolsBehavior(0, tokens))))
}

@MainActor @inline(never)
private func view1008(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).zIndex((node.double(1) ?? 0)))
}

@MainActor @inline(never)
private func view1009(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(ViewThatFits(in: (valueArgument_Axis_Set(node.argumentValue(0), tokens) ?? [.horizontal, .vertical]), content: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view1010(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(ZStack(alignment: (valueArgument_Alignment(node.argumentValue(0), tokens) ?? .center), content: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

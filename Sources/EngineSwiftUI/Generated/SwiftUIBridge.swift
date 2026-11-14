import Charts
import EngineVM
import Foundation
import SwiftUI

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

@MainActor
func value_AlternatingRowBackgroundBehavior(_ id: Int, _ tokens: RenderContext) -> AlternatingRowBackgroundBehavior {
    switch id {
    case 1: return AlternatingRowBackgroundBehavior.disabled
    case 2: return AlternatingRowBackgroundBehavior.enabled
    default: return AlternatingRowBackgroundBehavior.automatic
    }
}

@MainActor
func value_Angle(_ id: Int, _ tokens: RenderContext) -> Angle {
    switch id {
    default: return Angle.zero
    }
}

@MainActor
func value_Animation(_ id: Int, _ tokens: RenderContext) -> Animation {
    switch id {
    case 1: return Animation.bouncy
    case 2: return Animation.easeIn
    case 3: return Animation.easeInOut
    case 4: return Animation.easeOut
    case 5: return Animation.interactiveSpring
    case 6: return Animation.interpolatingSpring
    case 7: return Animation.linear
    case 8: return Animation.smooth
    case 9: return Animation.snappy
    case 10: return Animation.spring
    default: return Animation.`default`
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
    case 1: return ButtonRole.destructive
    default: return ButtonRole.cancel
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
    case 1: return ContentShapeKinds.dragPreview
    case 2: return ContentShapeKinds.focusEffect
    case 3: return ContentShapeKinds.interaction
    default: return ContentShapeKinds.accessibility
    }
}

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

@MainActor
func value_DialogSeverity(_ id: Int, _ tokens: RenderContext) -> DialogSeverity {
    switch id {
    case 1: return DialogSeverity.critical
    case 2: return DialogSeverity.standard
    default: return DialogSeverity.automatic
    }
}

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
    case 4: return tokens.font("footnote") ?? Font.footnote
    case 5: return tokens.font("headline") ?? Font.headline
    case 6: return tokens.font("largeTitle") ?? Font.largeTitle
    case 7: return tokens.font("subheadline") ?? Font.subheadline
    case 8: return tokens.font("title") ?? Font.title
    case 9: return tokens.font("title2") ?? Font.title2
    case 10: return tokens.font("title3") ?? Font.title3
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

@MainActor
func value_Image_DynamicRange(_ id: Int, _ tokens: RenderContext) -> Image.DynamicRange {
    switch id {
    case 1: return Image.DynamicRange.high
    case 2: return Image.DynamicRange.standard
    default: return Image.DynamicRange.constrainedHigh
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
func value_MenuActionDismissBehavior(_ id: Int, _ tokens: RenderContext) -> MenuActionDismissBehavior {
    switch id {
    case 1: return MenuActionDismissBehavior.enabled
    default: return MenuActionDismissBehavior.automatic
    }
}

@MainActor
func value_MenuOrder(_ id: Int, _ tokens: RenderContext) -> MenuOrder {
    switch id {
    case 1: return MenuOrder.fixed
    default: return MenuOrder.automatic
    }
}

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
    case 1: return SubmitLabel.`return`
    case 2: return SubmitLabel.done
    case 3: return SubmitLabel.go
    case 4: return SubmitLabel.join
    case 5: return SubmitLabel.next
    case 6: return SubmitLabel.route
    case 7: return SubmitLabel.search
    case 8: return SubmitLabel.send
    default: return SubmitLabel.`continue`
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
func value_TextAlignment(_ id: Int, _ tokens: RenderContext) -> TextAlignment {
    switch id {
    case 1: return TextAlignment.leading
    case 2: return TextAlignment.trailing
    default: return TextAlignment.center
    }
}

@MainActor
func value_TypesettingLanguage(_ id: Int, _ tokens: RenderContext) -> TypesettingLanguage {
    switch id {
    default: return TypesettingLanguage.automatic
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
func valueArgument_AccessibilityChildBehavior(_ argument: ViewArgument?, _ tokens: RenderContext) -> AccessibilityChildBehavior? {
    switch argument {
    case .int(let id)?: return value_AccessibilityChildBehavior(id, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_AccessibilityHeadingLevel(_ argument: ViewArgument?, _ tokens: RenderContext) -> AccessibilityHeadingLevel? {
    switch argument {
    case .int(let id)?: return value_AccessibilityHeadingLevel(id, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_AccessibilityTextContentType(_ argument: ViewArgument?, _ tokens: RenderContext) -> AccessibilityTextContentType? {
    switch argument {
    case .int(let id)?: return value_AccessibilityTextContentType(id, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_Alignment(_ argument: ViewArgument?, _ tokens: RenderContext) -> Alignment? {
    switch argument {
    case .int(let id)?: return value_Alignment(id, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_AlternatingRowBackgroundBehavior(_ argument: ViewArgument?, _ tokens: RenderContext) -> AlternatingRowBackgroundBehavior? {
    switch argument {
    case .int(let id)?: return value_AlternatingRowBackgroundBehavior(id, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_Angle(_ argument: ViewArgument?, _ tokens: RenderContext) -> Angle? {
    switch argument {
    case .int(let id)?: return value_Angle(id, tokens)
    case .view(let node)?: return valueNode_Angle(node, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_Animation(_ argument: ViewArgument?, _ tokens: RenderContext) -> Animation? {
    switch argument {
    case .int(let id)?: return value_Animation(id, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_AnnotationOverflowResolution(_ argument: ViewArgument?, _ tokens: RenderContext) -> AnnotationOverflowResolution? {
    switch argument {
    case .int(let id)?: return value_AnnotationOverflowResolution(id, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_AnnotationPosition(_ argument: ViewArgument?, _ tokens: RenderContext) -> AnnotationPosition? {
    switch argument {
    case .int(let id)?: return value_AnnotationPosition(id, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_AnyShapeStyleValue(_ argument: ViewArgument?, _ tokens: RenderContext) -> AnyShapeStyle? {
    switch argument {
    case .int(let id)?: return value_AnyShapeStyleValue(id, tokens)
    case .view(let node)?: return valueNode_Color(node, tokens).map(AnyShapeStyle.init)
    default: return nil
    }
}

@MainActor
func valueArgument_AnyTransition(_ argument: ViewArgument?, _ tokens: RenderContext) -> AnyTransition? {
    switch argument {
    case .int(let id)?: return value_AnyTransition(id, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_Axis(_ argument: ViewArgument?, _ tokens: RenderContext) -> Axis? {
    switch argument {
    case .int(let id)?: return value_Axis(id, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_Axis_Set(_ argument: ViewArgument?, _ tokens: RenderContext) -> Axis.Set? {
    switch argument {
    case .int(let id)?: return value_Axis_Set(id, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_BadgeProminence(_ argument: ViewArgument?, _ tokens: RenderContext) -> BadgeProminence? {
    switch argument {
    case .int(let id)?: return value_BadgeProminence(id, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_BlendMode(_ argument: ViewArgument?, _ tokens: RenderContext) -> BlendMode? {
    switch argument {
    case .int(let id)?: return value_BlendMode(id, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_ButtonBorderShape(_ argument: ViewArgument?, _ tokens: RenderContext) -> ButtonBorderShape? {
    switch argument {
    case .int(let id)?: return value_ButtonBorderShape(id, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_ButtonRepeatBehavior(_ argument: ViewArgument?, _ tokens: RenderContext) -> ButtonRepeatBehavior? {
    switch argument {
    case .int(let id)?: return value_ButtonRepeatBehavior(id, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_ButtonRole(_ argument: ViewArgument?, _ tokens: RenderContext) -> ButtonRole? {
    switch argument {
    case .int(let id)?: return value_ButtonRole(id, tokens)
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
    default: return nil
    }
}

@MainActor
func valueArgument_ColorRenderingMode(_ argument: ViewArgument?, _ tokens: RenderContext) -> ColorRenderingMode? {
    switch argument {
    case .int(let id)?: return value_ColorRenderingMode(id, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_ColorScheme(_ argument: ViewArgument?, _ tokens: RenderContext) -> ColorScheme? {
    switch argument {
    case .int(let id)?: return value_ColorScheme(id, tokens)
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

@MainActor
func valueArgument_ContentMarginPlacement(_ argument: ViewArgument?, _ tokens: RenderContext) -> ContentMarginPlacement? {
    switch argument {
    case .int(let id)?: return value_ContentMarginPlacement(id, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_ContentMode(_ argument: ViewArgument?, _ tokens: RenderContext) -> ContentMode? {
    switch argument {
    case .int(let id)?: return value_ContentMode(id, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_ContentShapeKinds(_ argument: ViewArgument?, _ tokens: RenderContext) -> ContentShapeKinds? {
    switch argument {
    case .int(let id)?: return value_ContentShapeKinds(id, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_ContentTransition(_ argument: ViewArgument?, _ tokens: RenderContext) -> ContentTransition? {
    switch argument {
    case .int(let id)?: return value_ContentTransition(id, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_ControlSize(_ argument: ViewArgument?, _ tokens: RenderContext) -> ControlSize? {
    switch argument {
    case .int(let id)?: return value_ControlSize(id, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_DialogSeverity(_ argument: ViewArgument?, _ tokens: RenderContext) -> DialogSeverity? {
    switch argument {
    case .int(let id)?: return value_DialogSeverity(id, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_DynamicTypeSize(_ argument: ViewArgument?, _ tokens: RenderContext) -> DynamicTypeSize? {
    switch argument {
    case .int(let id)?: return value_DynamicTypeSize(id, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_Edge_Set(_ argument: ViewArgument?, _ tokens: RenderContext) -> Edge.Set? {
    switch argument {
    case .int(let id)?: return value_Edge_Set(id, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_FileDialogBrowserOptions(_ argument: ViewArgument?, _ tokens: RenderContext) -> FileDialogBrowserOptions? {
    switch argument {
    case .int(let id)?: return value_FileDialogBrowserOptions(id, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_FocusInteractions(_ argument: ViewArgument?, _ tokens: RenderContext) -> FocusInteractions? {
    switch argument {
    case .int(let id)?: return value_FocusInteractions(id, tokens)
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
    default: return nil
    }
}

@MainActor
func valueArgument_Font_Leading(_ argument: ViewArgument?, _ tokens: RenderContext) -> Font.Leading? {
    switch argument {
    case .int(let id)?: return value_Font_Leading(id, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_Font_TextStyle(_ argument: ViewArgument?, _ tokens: RenderContext) -> Font.TextStyle? {
    switch argument {
    case .int(let id)?: return value_Font_TextStyle(id, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_Font_Weight(_ argument: ViewArgument?, _ tokens: RenderContext) -> Font.Weight? {
    switch argument {
    case .int(let id)?: return value_Font_Weight(id, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_Font_Width(_ argument: ViewArgument?, _ tokens: RenderContext) -> Font.Width? {
    switch argument {
    case .int(let id)?: return value_Font_Width(id, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_HorizontalAlignment(_ argument: ViewArgument?, _ tokens: RenderContext) -> HorizontalAlignment? {
    switch argument {
    case .int(let id)?: return value_HorizontalAlignment(id, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_HorizontalEdge(_ argument: ViewArgument?, _ tokens: RenderContext) -> HorizontalEdge? {
    switch argument {
    case .int(let id)?: return value_HorizontalEdge(id, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_Image_DynamicRange(_ argument: ViewArgument?, _ tokens: RenderContext) -> Image.DynamicRange? {
    switch argument {
    case .int(let id)?: return value_Image_DynamicRange(id, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_Image_Scale(_ argument: ViewArgument?, _ tokens: RenderContext) -> Image.Scale? {
    switch argument {
    case .int(let id)?: return value_Image_Scale(id, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_InterpolationMethod(_ argument: ViewArgument?, _ tokens: RenderContext) -> InterpolationMethod? {
    switch argument {
    case .int(let id)?: return value_InterpolationMethod(id, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_LayoutDirectionBehavior(_ argument: ViewArgument?, _ tokens: RenderContext) -> LayoutDirectionBehavior? {
    switch argument {
    case .int(let id)?: return value_LayoutDirectionBehavior(id, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_ListItemTint(_ argument: ViewArgument?, _ tokens: RenderContext) -> ListItemTint? {
    switch argument {
    case .int(let id)?: return value_ListItemTint(id, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_MarkDimension(_ argument: ViewArgument?, _ tokens: RenderContext) -> MarkDimension? {
    switch argument {
    case .int(let id)?: return value_MarkDimension(id, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_MarkStackingMethod(_ argument: ViewArgument?, _ tokens: RenderContext) -> MarkStackingMethod? {
    switch argument {
    case .int(let id)?: return value_MarkStackingMethod(id, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_MenuActionDismissBehavior(_ argument: ViewArgument?, _ tokens: RenderContext) -> MenuActionDismissBehavior? {
    switch argument {
    case .int(let id)?: return value_MenuActionDismissBehavior(id, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_MenuOrder(_ argument: ViewArgument?, _ tokens: RenderContext) -> MenuOrder? {
    switch argument {
    case .int(let id)?: return value_MenuOrder(id, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_PaletteSelectionEffect(_ argument: ViewArgument?, _ tokens: RenderContext) -> PaletteSelectionEffect? {
    switch argument {
    case .int(let id)?: return value_PaletteSelectionEffect(id, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_PinnedScrollableViews(_ argument: ViewArgument?, _ tokens: RenderContext) -> PinnedScrollableViews? {
    switch argument {
    case .int(let id)?: return value_PinnedScrollableViews(id, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_Prominence(_ argument: ViewArgument?, _ tokens: RenderContext) -> Prominence? {
    switch argument {
    case .int(let id)?: return value_Prominence(id, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_RedactionReasons(_ argument: ViewArgument?, _ tokens: RenderContext) -> RedactionReasons? {
    switch argument {
    case .int(let id)?: return value_RedactionReasons(id, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_RoundedCornerStyle(_ argument: ViewArgument?, _ tokens: RenderContext) -> RoundedCornerStyle? {
    switch argument {
    case .int(let id)?: return value_RoundedCornerStyle(id, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_SafeAreaRegions(_ argument: ViewArgument?, _ tokens: RenderContext) -> SafeAreaRegions? {
    switch argument {
    case .int(let id)?: return value_SafeAreaRegions(id, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_ScenePadding(_ argument: ViewArgument?, _ tokens: RenderContext) -> ScenePadding? {
    switch argument {
    case .int(let id)?: return value_ScenePadding(id, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_ScrollBounceBehavior(_ argument: ViewArgument?, _ tokens: RenderContext) -> ScrollBounceBehavior? {
    switch argument {
    case .int(let id)?: return value_ScrollBounceBehavior(id, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_ScrollDismissesKeyboardMode(_ argument: ViewArgument?, _ tokens: RenderContext) -> ScrollDismissesKeyboardMode? {
    switch argument {
    case .int(let id)?: return value_ScrollDismissesKeyboardMode(id, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_ScrollIndicatorVisibility(_ argument: ViewArgument?, _ tokens: RenderContext) -> ScrollIndicatorVisibility? {
    switch argument {
    case .int(let id)?: return value_ScrollIndicatorVisibility(id, tokens)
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
func valueArgument_SpringLoadingBehavior(_ argument: ViewArgument?, _ tokens: RenderContext) -> SpringLoadingBehavior? {
    switch argument {
    case .int(let id)?: return value_SpringLoadingBehavior(id, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_SubmitLabel(_ argument: ViewArgument?, _ tokens: RenderContext) -> SubmitLabel? {
    switch argument {
    case .int(let id)?: return value_SubmitLabel(id, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_SymbolRenderingMode(_ argument: ViewArgument?, _ tokens: RenderContext) -> SymbolRenderingMode? {
    switch argument {
    case .int(let id)?: return value_SymbolRenderingMode(id, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_SymbolVariants(_ argument: ViewArgument?, _ tokens: RenderContext) -> SymbolVariants? {
    switch argument {
    case .int(let id)?: return value_SymbolVariants(id, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_Text_Case(_ argument: ViewArgument?, _ tokens: RenderContext) -> Text.Case? {
    switch argument {
    case .int(let id)?: return value_Text_Case(id, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_Text_LineStyle_Pattern(_ argument: ViewArgument?, _ tokens: RenderContext) -> Text.LineStyle.Pattern? {
    switch argument {
    case .int(let id)?: return value_Text_LineStyle_Pattern(id, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_Text_Scale(_ argument: ViewArgument?, _ tokens: RenderContext) -> Text.Scale? {
    switch argument {
    case .int(let id)?: return value_Text_Scale(id, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_Text_TruncationMode(_ argument: ViewArgument?, _ tokens: RenderContext) -> Text.TruncationMode? {
    switch argument {
    case .int(let id)?: return value_Text_TruncationMode(id, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_TextAlignment(_ argument: ViewArgument?, _ tokens: RenderContext) -> TextAlignment? {
    switch argument {
    case .int(let id)?: return value_TextAlignment(id, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_TypesettingLanguage(_ argument: ViewArgument?, _ tokens: RenderContext) -> TypesettingLanguage? {
    switch argument {
    case .int(let id)?: return value_TypesettingLanguage(id, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_UnitPoint(_ argument: ViewArgument?, _ tokens: RenderContext) -> UnitPoint? {
    switch argument {
    case .int(let id)?: return value_UnitPoint(id, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_VerticalAlignment(_ argument: ViewArgument?, _ tokens: RenderContext) -> VerticalAlignment? {
    switch argument {
    case .int(let id)?: return value_VerticalAlignment(id, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_VerticalEdge(_ argument: ViewArgument?, _ tokens: RenderContext) -> VerticalEdge? {
    switch argument {
    case .int(let id)?: return value_VerticalEdge(id, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_VerticalEdge_Set(_ argument: ViewArgument?, _ tokens: RenderContext) -> VerticalEdge.Set? {
    switch argument {
    case .int(let id)?: return value_VerticalEdge_Set(id, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_Visibility(_ argument: ViewArgument?, _ tokens: RenderContext) -> Visibility? {
    switch argument {
    case .int(let id)?: return value_Visibility(id, tokens)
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
func valueNode_Color(_ node: ViewNode, _ tokens: RenderContext) -> Color? {
    if let id = node.staticValue { return value_Color(id, tokens) }
    switch node.api {
    case 86: return value86(node, tokens)
    case 88: return value88(node, tokens)
    case 89: return value89(node, tokens)
    case 90: return value90(node, tokens)
    case 92: return value92(node, tokens)
    case 94: return value94(node, tokens)
    default: return nil
    }
}

@MainActor
func valueNode_Font(_ node: ViewNode, _ tokens: RenderContext) -> Font? {
    if let id = node.staticValue { return value_Font(id, tokens) }
    switch node.api {
    case 119: return value119(node, tokens)
    case 120: return value120(node, tokens)
    case 121: return value121(node, tokens)
    case 122: return value122(node, tokens)
    case 123: return value123(node, tokens)
    case 124: return value124(node, tokens)
    case 125: return value125(node, tokens)
    case 126: return value126(node, tokens)
    case 127: return value127(node, tokens)
    case 128: return value128(node, tokens)
    case 129: return value129(node, tokens)
    case 130: return value130(node, tokens)
    case 131: return value131(node, tokens)
    case 132: return value132(node, tokens)
    case 133: return value133(node, tokens)
    case 134: return value134(node, tokens)
    case 135: return value135(node, tokens)
    default: return nil
    }
}

@MainActor
func renderText(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    switch node.api {
    case 369: return text369(node, tokens)
    case 370: return text370(node, tokens)
    case 371: return text371(node, tokens)
    case 372: return text372(node, tokens)
    case 374: return text374(node, tokens)
    case 375: return text375(node, tokens)
    case 376: return text376(node, tokens)
    case 377: return text377(node, tokens)
    case 378: return text378(node, tokens)
    case 379: return text379(node, tokens)
    case 380: return text380(node, tokens)
    case 381: return text381(node, tokens)
    case 382: return text382(node, tokens)
    case 383: return text383(node, tokens)
    case 384: return text384(node, tokens)
    case 385: return text385(node, tokens)
    case 386: return text386(node, tokens)
    case 392: return text392(node, tokens)
    case 393: return text393(node, tokens)
    case 394: return text394(node, tokens)
    case 395: return text395(node, tokens)
    case 396: return text396(node, tokens)
    case 397: return text397(node, tokens)
    case 398: return text398(node, tokens)
    case 399: return text399(node, tokens)
    case 400: return text400(node, tokens)
    case 401: return text401(node, tokens)
    case 402: return text402(node, tokens)
    case 403: return text403(node, tokens)
    case 404: return text404(node, tokens)
    case 405: return text405(node, tokens)
    case 407: return text407(node, tokens)
    case 408: return text408(node, tokens)
    case 409: return text409(node, tokens)
    default: return Text(verbatim: "")
    }
}

@MainActor
func renderView(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    switch node.api {
    case 5: return view5(node, tokens)
    case 19: return tokens.control(view19(node, tokens), node)
    case 22: return tokens.control(view22(node, tokens), node)
    case 25: return tokens.control(view25(node, tokens), node)
    case 28: return tokens.control(view28(node, tokens), node)
    case 31: return tokens.control(view31(node, tokens), node)
    case 34: return tokens.control(view34(node, tokens), node)
    case 38: return tokens.control(view38(node, tokens), node)
    case 39: return tokens.control(view39(node, tokens), node)
    case 40: return view40(node, tokens)
    case 43: return tokens.chart(view43(node, tokens))
    case 85: return view85(node, tokens)
    case 86: return view86(node, tokens)
    case 88: return view88(node, tokens)
    case 89: return view89(node, tokens)
    case 90: return view90(node, tokens)
    case 92: return view92(node, tokens)
    case 95: return view95(node, tokens)
    case 96: return view96(node, tokens)
    case 98: return view98(node, tokens)
    case 99: return view99(node, tokens)
    case 101: return view101(node, tokens)
    case 102: return view102(node, tokens)
    case 104: return view104(node, tokens)
    case 106: return view106(node, tokens)
    case 107: return view107(node, tokens)
    case 108: return view108(node, tokens)
    case 110: return view110(node, tokens)
    case 112: return view112(node, tokens)
    case 114: return view114(node, tokens)
    case 116: return view116(node, tokens)
    case 117: return view117(node, tokens)
    case 118: return view118(node, tokens)
    case 137: return view137(node, tokens)
    case 138: return view138(node, tokens)
    case 139: return view139(node, tokens)
    case 140: return view140(node, tokens)
    case 141: return view141(node, tokens)
    case 142: return view142(node, tokens)
    case 143: return view143(node, tokens)
    case 144: return view144(node, tokens)
    case 145: return view145(node, tokens)
    case 146: return view146(node, tokens)
    case 147: return view147(node, tokens)
    case 148: return view148(node, tokens)
    case 150: return view150(node, tokens)
    case 151: return view151(node, tokens)
    case 153: return view153(node, tokens)
    case 154: return view154(node, tokens)
    case 156: return view156(node, tokens)
    case 162: return view162(node, tokens)
    case 163: return view163(node, tokens)
    case 167: return view167(node, tokens)
    case 168: return view168(node, tokens)
    case 169: return view169(node, tokens)
    case 171: return view171(node, tokens)
    case 173: return view173(node, tokens)
    case 175: return view175(node, tokens)
    case 177: return view177(node, tokens)
    case 178: return view178(node, tokens)
    case 180: return view180(node, tokens)
    case 181: return view181(node, tokens)
    case 183: return view183(node, tokens)
    case 185: return view185(node, tokens)
    case 186: return view186(node, tokens)
    case 187: return view187(node, tokens)
    case 189: return view189(node, tokens)
    case 190: return view190(node, tokens)
    case 193: return view193(node, tokens)
    case 194: return view194(node, tokens)
    case 195: return view195(node, tokens)
    case 227: return view227(node, tokens)
    case 230: return view230(node, tokens)
    case 236: return view236(node, tokens)
    case 242: return view242(node, tokens)
    case 247: return view247(node, tokens)
    case 249: return view249(node, tokens)
    case 250: return view250(node, tokens)
    case 253: return view253(node, tokens)
    case 255: return view255(node, tokens)
    case 258: return view258(node, tokens)
    case 261: return view261(node, tokens)
    case 264: return view264(node, tokens)
    case 265: return view265(node, tokens)
    case 274: return view274(node, tokens)
    case 275: return view275(node, tokens)
    case 276: return view276(node, tokens)
    case 277: return view277(node, tokens)
    case 278: return view278(node, tokens)
    case 279: return view279(node, tokens)
    case 280: return view280(node, tokens)
    case 282: return view282(node, tokens)
    case 286: return view286(node, tokens)
    case 287: return view287(node, tokens)
    case 288: return view288(node, tokens)
    case 289: return view289(node, tokens)
    case 299: return view299(node, tokens)
    case 307: return view307(node, tokens)
    case 308: return view308(node, tokens)
    case 309: return view309(node, tokens)
    case 311: return view311(node, tokens)
    case 313: return view313(node, tokens)
    case 315: return view315(node, tokens)
    case 316: return view316(node, tokens)
    case 317: return view317(node, tokens)
    case 318: return view318(node, tokens)
    case 323: return view323(node, tokens)
    case 324: return view324(node, tokens)
    case 325: return view325(node, tokens)
    case 326: return view326(node, tokens)
    case 327: return view327(node, tokens)
    case 330: return tokens.control(view330(node, tokens), node)
    case 331: return tokens.control(view331(node, tokens), node)
    case 332: return tokens.control(view332(node, tokens), node)
    case 333: return tokens.control(view333(node, tokens), node)
    case 335: return view335(node, tokens)
    case 337: return tokens.control(view337(node, tokens), node)
    case 338: return tokens.control(view338(node, tokens), node)
    case 339: return tokens.control(view339(node, tokens), node)
    case 340: return tokens.control(view340(node, tokens), node)
    case 344: return tokens.control(view344(node, tokens), node)
    case 345: return tokens.control(view345(node, tokens), node)
    case 346: return tokens.control(view346(node, tokens), node)
    case 347: return tokens.control(view347(node, tokens), node)
    case 351: return tokens.control(view351(node, tokens), node)
    case 352: return tokens.control(view352(node, tokens), node)
    case 353: return tokens.control(view353(node, tokens), node)
    case 354: return tokens.control(view354(node, tokens), node)
    case 359: return tokens.control(view359(node, tokens), node)
    case 360: return tokens.control(view360(node, tokens), node)
    case 361: return tokens.control(view361(node, tokens), node)
    case 362: return tokens.control(view362(node, tokens), node)
    case 363: return tokens.control(view363(node, tokens), node)
    case 364: return tokens.control(view364(node, tokens), node)
    case 365: return tokens.control(view365(node, tokens), node)
    case 366: return tokens.control(view366(node, tokens), node)
    case 410: return tokens.control(view410(node, tokens), node)
    case 411: return tokens.control(view411(node, tokens), node)
    case 423: return tokens.control(view423(node, tokens), node)
    case 429: return tokens.control(view429(node, tokens), node)
    case 430: return tokens.control(view430(node, tokens), node)
    case 442: return tokens.control(view442(node, tokens), node)
    case 443: return tokens.control(view443(node, tokens), node)
    case 448: return tokens.control(view448(node, tokens), node)
    case 454: return tokens.control(view454(node, tokens), node)
    case 460: return tokens.control(view460(node, tokens), node)
    case 465: return tokens.control(view465(node, tokens), node)
    case 468: return view468(node, tokens)
    case 469: return view469(node, tokens)
    case 470: return view470(node, tokens)
    case 471: return view471(node, tokens)
    case 472: return view472(node, tokens)
    case 473: return view473(node, tokens)
    case 474: return view474(node, tokens)
    case 475: return view475(node, tokens)
    case 476: return view476(node, tokens)
    case 477: return view477(node, tokens)
    case 478: return view478(node, tokens)
    case 479: return view479(node, tokens)
    case 480: return view480(node, tokens)
    case 481: return view481(node, tokens)
    case 482: return view482(node, tokens)
    case 485: return view485(node, tokens)
    case 487: return view487(node, tokens)
    case 489: return view489(node, tokens)
    case 490: return view490(node, tokens)
    case 492: return view492(node, tokens)
    case 493: return view493(node, tokens)
    case 494: return view494(node, tokens)
    case 496: return view496(node, tokens)
    case 497: return view497(node, tokens)
    case 498: return view498(node, tokens)
    case 499: return view499(node, tokens)
    case 500: return view500(node, tokens)
    case 502: return view502(node, tokens)
    case 503: return view503(node, tokens)
    case 504: return view504(node, tokens)
    case 505: return view505(node, tokens)
    case 506: return view506(node, tokens)
    case 507: return view507(node, tokens)
    case 508: return view508(node, tokens)
    case 509: return view509(node, tokens)
    case 510: return view510(node, tokens)
    case 511: return view511(node, tokens)
    case 512: return view512(node, tokens)
    case 513: return view513(node, tokens)
    case 514: return view514(node, tokens)
    case 515: return view515(node, tokens)
    case 516: return view516(node, tokens)
    case 518: return view518(node, tokens)
    case 519: return view519(node, tokens)
    case 520: return view520(node, tokens)
    case 521: return view521(node, tokens)
    case 522: return view522(node, tokens)
    case 524: return view524(node, tokens)
    case 525: return view525(node, tokens)
    case 526: return view526(node, tokens)
    case 527: return view527(node, tokens)
    case 528: return view528(node, tokens)
    case 529: return view529(node, tokens)
    case 530: return view530(node, tokens)
    case 531: return view531(node, tokens)
    case 532: return view532(node, tokens)
    case 533: return view533(node, tokens)
    case 534: return view534(node, tokens)
    case 535: return view535(node, tokens)
    case 537: return view537(node, tokens)
    case 538: return view538(node, tokens)
    case 539: return view539(node, tokens)
    case 542: return view542(node, tokens)
    case 543: return view543(node, tokens)
    case 544: return view544(node, tokens)
    case 545: return view545(node, tokens)
    case 546: return view546(node, tokens)
    case 547: return view547(node, tokens)
    case 548: return view548(node, tokens)
    case 549: return view549(node, tokens)
    case 550: return view550(node, tokens)
    case 551: return view551(node, tokens)
    case 552: return view552(node, tokens)
    case 553: return view553(node, tokens)
    case 554: return view554(node, tokens)
    case 555: return view555(node, tokens)
    case 557: return view557(node, tokens)
    case 558: return view558(node, tokens)
    case 559: return view559(node, tokens)
    case 560: return view560(node, tokens)
    case 561: return view561(node, tokens)
    case 562: return view562(node, tokens)
    case 564: return view564(node, tokens)
    case 565: return view565(node, tokens)
    case 566: return view566(node, tokens)
    case 567: return view567(node, tokens)
    case 568: return view568(node, tokens)
    case 570: return view570(node, tokens)
    case 571: return view571(node, tokens)
    case 572: return view572(node, tokens)
    case 574: return view574(node, tokens)
    case 575: return view575(node, tokens)
    case 576: return view576(node, tokens)
    case 577: return view577(node, tokens)
    case 578: return view578(node, tokens)
    case 579: return view579(node, tokens)
    case 580: return view580(node, tokens)
    case 581: return view581(node, tokens)
    case 582: return view582(node, tokens)
    case 583: return view583(node, tokens)
    case 584: return view584(node, tokens)
    case 585: return view585(node, tokens)
    case 586: return view586(node, tokens)
    case 587: return view587(node, tokens)
    case 588: return view588(node, tokens)
    case 589: return view589(node, tokens)
    case 590: return view590(node, tokens)
    case 591: return view591(node, tokens)
    case 592: return view592(node, tokens)
    case 593: return view593(node, tokens)
    case 594: return view594(node, tokens)
    case 595: return view595(node, tokens)
    case 596: return view596(node, tokens)
    case 597: return view597(node, tokens)
    case 598: return view598(node, tokens)
    case 599: return view599(node, tokens)
    case 600: return view600(node, tokens)
    case 601: return view601(node, tokens)
    case 602: return view602(node, tokens)
    case 604: return view604(node, tokens)
    case 605: return view605(node, tokens)
    case 606: return view606(node, tokens)
    case 607: return view607(node, tokens)
    case 608: return view608(node, tokens)
    case 609: return view609(node, tokens)
    case 610: return view610(node, tokens)
    case 611: return view611(node, tokens)
    case 612: return view612(node, tokens)
    case 613: return view613(node, tokens)
    case 614: return view614(node, tokens)
    case 615: return view615(node, tokens)
    case 616: return view616(node, tokens)
    case 617: return view617(node, tokens)
    case 618: return view618(node, tokens)
    case 619: return view619(node, tokens)
    case 620: return view620(node, tokens)
    case 622: return view622(node, tokens)
    case 623: return view623(node, tokens)
    case 624: return view624(node, tokens)
    case 625: return view625(node, tokens)
    case 626: return view626(node, tokens)
    case 627: return view627(node, tokens)
    case 628: return view628(node, tokens)
    case 629: return view629(node, tokens)
    case 630: return view630(node, tokens)
    case 632: return view632(node, tokens)
    case 633: return view633(node, tokens)
    case 634: return view634(node, tokens)
    case 635: return view635(node, tokens)
    case 636: return view636(node, tokens)
    case 637: return view637(node, tokens)
    case 638: return view638(node, tokens)
    case 639: return view639(node, tokens)
    case 640: return view640(node, tokens)
    case 641: return view641(node, tokens)
    case 642: return view642(node, tokens)
    case 643: return view643(node, tokens)
    case 644: return view644(node, tokens)
    case 645: return view645(node, tokens)
    case 646: return view646(node, tokens)
    case 648: return view648(node, tokens)
    case 649: return view649(node, tokens)
    case 650: return view650(node, tokens)
    case 651: return view651(node, tokens)
    case 653: return view653(node, tokens)
    case 654: return view654(node, tokens)
    case 655: return view655(node, tokens)
    case 656: return view656(node, tokens)
    case 658: return view658(node, tokens)
    case 659: return view659(node, tokens)
    case 660: return view660(node, tokens)
    case 662: return view662(node, tokens)
    case 663: return view663(node, tokens)
    case 664: return view664(node, tokens)
    case 665: return view665(node, tokens)
    case 666: return view666(node, tokens)
    case 667: return view667(node, tokens)
    case 668: return view668(node, tokens)
    case 669: return view669(node, tokens)
    case 671: return view671(node, tokens)
    case 672: return view672(node, tokens)
    case 673: return view673(node, tokens)
    case 675: return view675(node, tokens)
    case 676: return view676(node, tokens)
    case 677: return view677(node, tokens)
    case 678: return view678(node, tokens)
    case 679: return view679(node, tokens)
    case 680: return view680(node, tokens)
    case 681: return view681(node, tokens)
    case 682: return view682(node, tokens)
    case 683: return view683(node, tokens)
    case 684: return view684(node, tokens)
    case 685: return view685(node, tokens)
    case 686: return view686(node, tokens)
    case 688: return view688(node, tokens)
    case 689: return view689(node, tokens)
    case 691: return view691(node, tokens)
    case 692: return view692(node, tokens)
    case 693: return view693(node, tokens)
    case 694: return view694(node, tokens)
    case 695: return view695(node, tokens)
    case 696: return view696(node, tokens)
    case 697: return view697(node, tokens)
    case 698: return view698(node, tokens)
    case 699: return view699(node, tokens)
    case 700: return view700(node, tokens)
    case 701: return view701(node, tokens)
    case 702: return view702(node, tokens)
    case 703: return view703(node, tokens)
    case 704: return view704(node, tokens)
    case 705: return view705(node, tokens)
    case 706: return view706(node, tokens)
    case 707: return view707(node, tokens)
    case 708: return view708(node, tokens)
    case 709: return view709(node, tokens)
    case 710: return view710(node, tokens)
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
    case 724: return view724(node, tokens)
    case 725: return view725(node, tokens)
    case 726: return view726(node, tokens)
    case 727: return view727(node, tokens)
    case 728: return view728(node, tokens)
    case 729: return view729(node, tokens)
    default: return AnyView(SpecialView(node: node, tokens: tokens))
    }
}

@MainActor
func renderChartContent(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch node.api {
    case 6: return chart6(node, tokens)
    case 7: return chart7(node, tokens)
    case 8: return chart8(node, tokens)
    case 9: return chart9(node, tokens)
    case 10: return chart10(node, tokens)
    case 11: return chart11(node, tokens)
    case 12: return chart12(node, tokens)
    case 13: return chart13(node, tokens)
    case 14: return chart14(node, tokens)
    case 15: return chart15(node, tokens)
    case 16: return chart16(node, tokens)
    case 17: return chart17(node, tokens)
    case 18: return chart18(node, tokens)
    case 44: return chart44(node, tokens)
    case 45: return chart45(node, tokens)
    case 46: return chart46(node, tokens)
    case 47: return chart47(node, tokens)
    case 48: return chart48(node, tokens)
    case 50: return chart50(node, tokens)
    case 51: return chart51(node, tokens)
    case 52: return chart52(node, tokens)
    case 54: return chart54(node, tokens)
    case 56: return chart56(node, tokens)
    case 58: return chart58(node, tokens)
    case 59: return chart59(node, tokens)
    case 60: return chart60(node, tokens)
    case 61: return chart61(node, tokens)
    case 63: return chart63(node, tokens)
    case 64: return chart64(node, tokens)
    case 65: return chart65(node, tokens)
    case 66: return chart66(node, tokens)
    case 68: return chart68(node, tokens)
    case 69: return chart69(node, tokens)
    case 71: return chart71(node, tokens)
    case 72: return chart72(node, tokens)
    case 73: return chart73(node, tokens)
    case 74: return chart74(node, tokens)
    case 75: return chart75(node, tokens)
    case 76: return chart76(node, tokens)
    case 77: return chart77(node, tokens)
    case 79: return chart79(node, tokens)
    case 80: return chart80(node, tokens)
    case 81: return chart81(node, tokens)
    case 83: return chart83(node, tokens)
    case 84: return chart84(node, tokens)
    case 196: return chart196(node, tokens)
    case 197: return chart197(node, tokens)
    case 271: return chart271(node, tokens)
    case 272: return chart272(node, tokens)
    case 273: return chart273(node, tokens)
    case 290: return chart290(node, tokens)
    case 291: return chart291(node, tokens)
    case 292: return chart292(node, tokens)
    case 293: return chart293(node, tokens)
    case 294: return chart294(node, tokens)
    case 295: return chart295(node, tokens)
    case 296: return chart296(node, tokens)
    case 297: return chart297(node, tokens)
    case 298: return chart298(node, tokens)
    case 301: return chart301(node, tokens)
    case 302: return chart302(node, tokens)
    case 303: return chart303(node, tokens)
    case 304: return chart304(node, tokens)
    case 305: return chart305(node, tokens)
    case 306: return chart306(node, tokens)
    default: return specialChartContent(node, tokens)
    }
}

@MainActor
func shapeArgument(_ node: ViewNode, _ tokens: RenderContext) -> AnyShape {
    switch node.api {
    case 5: return AnyShape(shape5(node, tokens))
    case 40: return AnyShape(shape40(node, tokens))
    case 85: return AnyShape(shape85(node, tokens))
    case 95: return AnyShape(shape95(node, tokens))
    case 117: return AnyShape(shape117(node, tokens))
    case 265: return AnyShape(shape265(node, tokens))
    case 289: return AnyShape(shape289(node, tokens))
    case 299: return AnyShape(shape299(node, tokens))
    case 468: return AnyShape(shape468(node, tokens))
    default: return AnyShape(Rectangle())
    }
}

@MainActor @inline(never)
private func shape5(_ node: ViewNode, _ tokens: RenderContext) -> AnyShape {
    AnyShape(shapeArgument(node.view(0), tokens))
}

@MainActor @inline(never)
private func shape40(_ node: ViewNode, _ tokens: RenderContext) -> Capsule {
    Capsule(style: (valueArgument_RoundedCornerStyle(node.argumentValue(0), tokens) ?? .continuous))
}

@MainActor @inline(never)
private func shape85(_ node: ViewNode, _ tokens: RenderContext) -> Circle {
    Circle()
}

@MainActor @inline(never)
private func shape95(_ node: ViewNode, _ tokens: RenderContext) -> ContainerRelativeShape {
    ContainerRelativeShape()
}

@MainActor @inline(never)
private func shape117(_ node: ViewNode, _ tokens: RenderContext) -> Ellipse {
    Ellipse()
}

@MainActor @inline(never)
private func shape265(_ node: ViewNode, _ tokens: RenderContext) -> Path {
    Path()
}

@MainActor @inline(never)
private func shape289(_ node: ViewNode, _ tokens: RenderContext) -> Rectangle {
    Rectangle()
}

@MainActor @inline(never)
private func shape299(_ node: ViewNode, _ tokens: RenderContext) -> RoundedRectangle {
    RoundedRectangle(cornerRadius: (node.cgFloat(0) ?? 0), style: (valueArgument_RoundedCornerStyle(node.argumentValue(1), tokens) ?? .continuous))
}

@MainActor @inline(never)
private func shape468(_ node: ViewNode, _ tokens: RenderContext) -> UnevenRoundedRectangle {
    UnevenRoundedRectangle(topLeadingRadius: (node.cgFloat(0) ?? 0), bottomLeadingRadius: (node.cgFloat(1) ?? 0), bottomTrailingRadius: (node.cgFloat(2) ?? 0), topTrailingRadius: (node.cgFloat(3) ?? 0), style: (valueArgument_RoundedCornerStyle(node.argumentValue(4), tokens) ?? .continuous))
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
private func view5(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(AnyShape(shapeArgument(node.view(0), tokens)))
}

@MainActor @inline(never)
private func chart6(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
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
    case (.int, .string, .string): return AnyChartContent(AreaMark(x: node.plottable(0, as: Int.self), y: node.plottable(1, as: String.self), series: node.plottable(2, as: String.self), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(3), tokens) ?? .standard)))
    case (.int, .string, .int): return AnyChartContent(AreaMark(x: node.plottable(0, as: Int.self), y: node.plottable(1, as: String.self), series: node.plottable(2, as: Int.self), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(3), tokens) ?? .standard)))
    case (.int, .string, .double): return AnyChartContent(AreaMark(x: node.plottable(0, as: Int.self), y: node.plottable(1, as: String.self), series: node.plottable(2, as: Double.self), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(3), tokens) ?? .standard)))
    case (.int, .int, .string): return AnyChartContent(AreaMark(x: node.plottable(0, as: Int.self), y: node.plottable(1, as: Int.self), series: node.plottable(2, as: String.self), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(3), tokens) ?? .standard)))
    case (.int, .int, .int): return AnyChartContent(AreaMark(x: node.plottable(0, as: Int.self), y: node.plottable(1, as: Int.self), series: node.plottable(2, as: Int.self), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(3), tokens) ?? .standard)))
    case (.int, .int, .double): return AnyChartContent(AreaMark(x: node.plottable(0, as: Int.self), y: node.plottable(1, as: Int.self), series: node.plottable(2, as: Double.self), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(3), tokens) ?? .standard)))
    case (.int, .double, .string): return AnyChartContent(AreaMark(x: node.plottable(0, as: Int.self), y: node.plottable(1, as: Double.self), series: node.plottable(2, as: String.self), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(3), tokens) ?? .standard)))
    case (.int, .double, .int): return AnyChartContent(AreaMark(x: node.plottable(0, as: Int.self), y: node.plottable(1, as: Double.self), series: node.plottable(2, as: Int.self), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(3), tokens) ?? .standard)))
    case (.int, .double, .double): return AnyChartContent(AreaMark(x: node.plottable(0, as: Int.self), y: node.plottable(1, as: Double.self), series: node.plottable(2, as: Double.self), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(3), tokens) ?? .standard)))
    case (.double, .string, .string): return AnyChartContent(AreaMark(x: node.plottable(0, as: Double.self), y: node.plottable(1, as: String.self), series: node.plottable(2, as: String.self), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(3), tokens) ?? .standard)))
    case (.double, .string, .int): return AnyChartContent(AreaMark(x: node.plottable(0, as: Double.self), y: node.plottable(1, as: String.self), series: node.plottable(2, as: Int.self), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(3), tokens) ?? .standard)))
    case (.double, .string, .double): return AnyChartContent(AreaMark(x: node.plottable(0, as: Double.self), y: node.plottable(1, as: String.self), series: node.plottable(2, as: Double.self), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(3), tokens) ?? .standard)))
    case (.double, .int, .string): return AnyChartContent(AreaMark(x: node.plottable(0, as: Double.self), y: node.plottable(1, as: Int.self), series: node.plottable(2, as: String.self), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(3), tokens) ?? .standard)))
    case (.double, .int, .int): return AnyChartContent(AreaMark(x: node.plottable(0, as: Double.self), y: node.plottable(1, as: Int.self), series: node.plottable(2, as: Int.self), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(3), tokens) ?? .standard)))
    case (.double, .int, .double): return AnyChartContent(AreaMark(x: node.plottable(0, as: Double.self), y: node.plottable(1, as: Int.self), series: node.plottable(2, as: Double.self), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(3), tokens) ?? .standard)))
    case (.double, .double, .string): return AnyChartContent(AreaMark(x: node.plottable(0, as: Double.self), y: node.plottable(1, as: Double.self), series: node.plottable(2, as: String.self), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(3), tokens) ?? .standard)))
    case (.double, .double, .int): return AnyChartContent(AreaMark(x: node.plottable(0, as: Double.self), y: node.plottable(1, as: Double.self), series: node.plottable(2, as: Int.self), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(3), tokens) ?? .standard)))
    default: return AnyChartContent(AreaMark(x: node.plottable(0, as: Double.self), y: node.plottable(1, as: Double.self), series: node.plottable(2, as: Double.self), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(3), tokens) ?? .standard)))
    }
}

@MainActor @inline(never)
private func chart7(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch (node.plottableKind(0), node.plottableKind(1)) {
    case (.string, .string): return AnyChartContent(AreaMark(x: node.plottable(0, as: String.self), y: node.plottable(1, as: String.self), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(2), tokens) ?? .standard)))
    case (.string, .int): return AnyChartContent(AreaMark(x: node.plottable(0, as: String.self), y: node.plottable(1, as: Int.self), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(2), tokens) ?? .standard)))
    case (.string, .double): return AnyChartContent(AreaMark(x: node.plottable(0, as: String.self), y: node.plottable(1, as: Double.self), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(2), tokens) ?? .standard)))
    case (.int, .string): return AnyChartContent(AreaMark(x: node.plottable(0, as: Int.self), y: node.plottable(1, as: String.self), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(2), tokens) ?? .standard)))
    case (.int, .int): return AnyChartContent(AreaMark(x: node.plottable(0, as: Int.self), y: node.plottable(1, as: Int.self), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(2), tokens) ?? .standard)))
    case (.int, .double): return AnyChartContent(AreaMark(x: node.plottable(0, as: Int.self), y: node.plottable(1, as: Double.self), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(2), tokens) ?? .standard)))
    case (.double, .string): return AnyChartContent(AreaMark(x: node.plottable(0, as: Double.self), y: node.plottable(1, as: String.self), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(2), tokens) ?? .standard)))
    case (.double, .int): return AnyChartContent(AreaMark(x: node.plottable(0, as: Double.self), y: node.plottable(1, as: Int.self), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(2), tokens) ?? .standard)))
    default: return AnyChartContent(AreaMark(x: node.plottable(0, as: Double.self), y: node.plottable(1, as: Double.self), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(2), tokens) ?? .standard)))
    }
}

@MainActor @inline(never)
private func chart8(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch (node.plottableKind(0), node.plottableKind(1)) {
    case (.string, .string): return AnyChartContent(AreaMark(x: node.plottable(0, as: String.self), yStart: node.plottable(1, as: String.self), yEnd: node.plottable(2, as: String.self)))
    case (.string, .int): return AnyChartContent(AreaMark(x: node.plottable(0, as: String.self), yStart: node.plottable(1, as: Int.self), yEnd: node.plottable(2, as: Int.self)))
    case (.string, .double): return AnyChartContent(AreaMark(x: node.plottable(0, as: String.self), yStart: node.plottable(1, as: Double.self), yEnd: node.plottable(2, as: Double.self)))
    case (.int, .string): return AnyChartContent(AreaMark(x: node.plottable(0, as: Int.self), yStart: node.plottable(1, as: String.self), yEnd: node.plottable(2, as: String.self)))
    case (.int, .int): return AnyChartContent(AreaMark(x: node.plottable(0, as: Int.self), yStart: node.plottable(1, as: Int.self), yEnd: node.plottable(2, as: Int.self)))
    case (.int, .double): return AnyChartContent(AreaMark(x: node.plottable(0, as: Int.self), yStart: node.plottable(1, as: Double.self), yEnd: node.plottable(2, as: Double.self)))
    case (.double, .string): return AnyChartContent(AreaMark(x: node.plottable(0, as: Double.self), yStart: node.plottable(1, as: String.self), yEnd: node.plottable(2, as: String.self)))
    case (.double, .int): return AnyChartContent(AreaMark(x: node.plottable(0, as: Double.self), yStart: node.plottable(1, as: Int.self), yEnd: node.plottable(2, as: Int.self)))
    default: return AnyChartContent(AreaMark(x: node.plottable(0, as: Double.self), yStart: node.plottable(1, as: Double.self), yEnd: node.plottable(2, as: Double.self)))
    }
}

@MainActor @inline(never)
private func chart9(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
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
    case (.int, .string, .string): return AnyChartContent(AreaMark(x: node.plottable(0, as: Int.self), yStart: node.plottable(1, as: String.self), yEnd: node.plottable(2, as: String.self), series: node.plottable(3, as: String.self)))
    case (.int, .string, .int): return AnyChartContent(AreaMark(x: node.plottable(0, as: Int.self), yStart: node.plottable(1, as: String.self), yEnd: node.plottable(2, as: String.self), series: node.plottable(3, as: Int.self)))
    case (.int, .string, .double): return AnyChartContent(AreaMark(x: node.plottable(0, as: Int.self), yStart: node.plottable(1, as: String.self), yEnd: node.plottable(2, as: String.self), series: node.plottable(3, as: Double.self)))
    case (.int, .int, .string): return AnyChartContent(AreaMark(x: node.plottable(0, as: Int.self), yStart: node.plottable(1, as: Int.self), yEnd: node.plottable(2, as: Int.self), series: node.plottable(3, as: String.self)))
    case (.int, .int, .int): return AnyChartContent(AreaMark(x: node.plottable(0, as: Int.self), yStart: node.plottable(1, as: Int.self), yEnd: node.plottable(2, as: Int.self), series: node.plottable(3, as: Int.self)))
    case (.int, .int, .double): return AnyChartContent(AreaMark(x: node.plottable(0, as: Int.self), yStart: node.plottable(1, as: Int.self), yEnd: node.plottable(2, as: Int.self), series: node.plottable(3, as: Double.self)))
    case (.int, .double, .string): return AnyChartContent(AreaMark(x: node.plottable(0, as: Int.self), yStart: node.plottable(1, as: Double.self), yEnd: node.plottable(2, as: Double.self), series: node.plottable(3, as: String.self)))
    case (.int, .double, .int): return AnyChartContent(AreaMark(x: node.plottable(0, as: Int.self), yStart: node.plottable(1, as: Double.self), yEnd: node.plottable(2, as: Double.self), series: node.plottable(3, as: Int.self)))
    case (.int, .double, .double): return AnyChartContent(AreaMark(x: node.plottable(0, as: Int.self), yStart: node.plottable(1, as: Double.self), yEnd: node.plottable(2, as: Double.self), series: node.plottable(3, as: Double.self)))
    case (.double, .string, .string): return AnyChartContent(AreaMark(x: node.plottable(0, as: Double.self), yStart: node.plottable(1, as: String.self), yEnd: node.plottable(2, as: String.self), series: node.plottable(3, as: String.self)))
    case (.double, .string, .int): return AnyChartContent(AreaMark(x: node.plottable(0, as: Double.self), yStart: node.plottable(1, as: String.self), yEnd: node.plottable(2, as: String.self), series: node.plottable(3, as: Int.self)))
    case (.double, .string, .double): return AnyChartContent(AreaMark(x: node.plottable(0, as: Double.self), yStart: node.plottable(1, as: String.self), yEnd: node.plottable(2, as: String.self), series: node.plottable(3, as: Double.self)))
    case (.double, .int, .string): return AnyChartContent(AreaMark(x: node.plottable(0, as: Double.self), yStart: node.plottable(1, as: Int.self), yEnd: node.plottable(2, as: Int.self), series: node.plottable(3, as: String.self)))
    case (.double, .int, .int): return AnyChartContent(AreaMark(x: node.plottable(0, as: Double.self), yStart: node.plottable(1, as: Int.self), yEnd: node.plottable(2, as: Int.self), series: node.plottable(3, as: Int.self)))
    case (.double, .int, .double): return AnyChartContent(AreaMark(x: node.plottable(0, as: Double.self), yStart: node.plottable(1, as: Int.self), yEnd: node.plottable(2, as: Int.self), series: node.plottable(3, as: Double.self)))
    case (.double, .double, .string): return AnyChartContent(AreaMark(x: node.plottable(0, as: Double.self), yStart: node.plottable(1, as: Double.self), yEnd: node.plottable(2, as: Double.self), series: node.plottable(3, as: String.self)))
    case (.double, .double, .int): return AnyChartContent(AreaMark(x: node.plottable(0, as: Double.self), yStart: node.plottable(1, as: Double.self), yEnd: node.plottable(2, as: Double.self), series: node.plottable(3, as: Int.self)))
    default: return AnyChartContent(AreaMark(x: node.plottable(0, as: Double.self), yStart: node.plottable(1, as: Double.self), yEnd: node.plottable(2, as: Double.self), series: node.plottable(3, as: Double.self)))
    }
}

@MainActor @inline(never)
private func chart10(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch (node.plottableKind(0), node.plottableKind(2)) {
    case (.string, .string): return AnyChartContent(AreaMark(xStart: node.plottable(0, as: String.self), xEnd: node.plottable(1, as: String.self), y: node.plottable(2, as: String.self)))
    case (.string, .int): return AnyChartContent(AreaMark(xStart: node.plottable(0, as: String.self), xEnd: node.plottable(1, as: String.self), y: node.plottable(2, as: Int.self)))
    case (.string, .double): return AnyChartContent(AreaMark(xStart: node.plottable(0, as: String.self), xEnd: node.plottable(1, as: String.self), y: node.plottable(2, as: Double.self)))
    case (.int, .string): return AnyChartContent(AreaMark(xStart: node.plottable(0, as: Int.self), xEnd: node.plottable(1, as: Int.self), y: node.plottable(2, as: String.self)))
    case (.int, .int): return AnyChartContent(AreaMark(xStart: node.plottable(0, as: Int.self), xEnd: node.plottable(1, as: Int.self), y: node.plottable(2, as: Int.self)))
    case (.int, .double): return AnyChartContent(AreaMark(xStart: node.plottable(0, as: Int.self), xEnd: node.plottable(1, as: Int.self), y: node.plottable(2, as: Double.self)))
    case (.double, .string): return AnyChartContent(AreaMark(xStart: node.plottable(0, as: Double.self), xEnd: node.plottable(1, as: Double.self), y: node.plottable(2, as: String.self)))
    case (.double, .int): return AnyChartContent(AreaMark(xStart: node.plottable(0, as: Double.self), xEnd: node.plottable(1, as: Double.self), y: node.plottable(2, as: Int.self)))
    default: return AnyChartContent(AreaMark(xStart: node.plottable(0, as: Double.self), xEnd: node.plottable(1, as: Double.self), y: node.plottable(2, as: Double.self)))
    }
}

@MainActor @inline(never)
private func chart11(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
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
    case (.int, .string, .string): return AnyChartContent(AreaMark(xStart: node.plottable(0, as: Int.self), xEnd: node.plottable(1, as: Int.self), y: node.plottable(2, as: String.self), series: node.plottable(3, as: String.self)))
    case (.int, .string, .int): return AnyChartContent(AreaMark(xStart: node.plottable(0, as: Int.self), xEnd: node.plottable(1, as: Int.self), y: node.plottable(2, as: String.self), series: node.plottable(3, as: Int.self)))
    case (.int, .string, .double): return AnyChartContent(AreaMark(xStart: node.plottable(0, as: Int.self), xEnd: node.plottable(1, as: Int.self), y: node.plottable(2, as: String.self), series: node.plottable(3, as: Double.self)))
    case (.int, .int, .string): return AnyChartContent(AreaMark(xStart: node.plottable(0, as: Int.self), xEnd: node.plottable(1, as: Int.self), y: node.plottable(2, as: Int.self), series: node.plottable(3, as: String.self)))
    case (.int, .int, .int): return AnyChartContent(AreaMark(xStart: node.plottable(0, as: Int.self), xEnd: node.plottable(1, as: Int.self), y: node.plottable(2, as: Int.self), series: node.plottable(3, as: Int.self)))
    case (.int, .int, .double): return AnyChartContent(AreaMark(xStart: node.plottable(0, as: Int.self), xEnd: node.plottable(1, as: Int.self), y: node.plottable(2, as: Int.self), series: node.plottable(3, as: Double.self)))
    case (.int, .double, .string): return AnyChartContent(AreaMark(xStart: node.plottable(0, as: Int.self), xEnd: node.plottable(1, as: Int.self), y: node.plottable(2, as: Double.self), series: node.plottable(3, as: String.self)))
    case (.int, .double, .int): return AnyChartContent(AreaMark(xStart: node.plottable(0, as: Int.self), xEnd: node.plottable(1, as: Int.self), y: node.plottable(2, as: Double.self), series: node.plottable(3, as: Int.self)))
    case (.int, .double, .double): return AnyChartContent(AreaMark(xStart: node.plottable(0, as: Int.self), xEnd: node.plottable(1, as: Int.self), y: node.plottable(2, as: Double.self), series: node.plottable(3, as: Double.self)))
    case (.double, .string, .string): return AnyChartContent(AreaMark(xStart: node.plottable(0, as: Double.self), xEnd: node.plottable(1, as: Double.self), y: node.plottable(2, as: String.self), series: node.plottable(3, as: String.self)))
    case (.double, .string, .int): return AnyChartContent(AreaMark(xStart: node.plottable(0, as: Double.self), xEnd: node.plottable(1, as: Double.self), y: node.plottable(2, as: String.self), series: node.plottable(3, as: Int.self)))
    case (.double, .string, .double): return AnyChartContent(AreaMark(xStart: node.plottable(0, as: Double.self), xEnd: node.plottable(1, as: Double.self), y: node.plottable(2, as: String.self), series: node.plottable(3, as: Double.self)))
    case (.double, .int, .string): return AnyChartContent(AreaMark(xStart: node.plottable(0, as: Double.self), xEnd: node.plottable(1, as: Double.self), y: node.plottable(2, as: Int.self), series: node.plottable(3, as: String.self)))
    case (.double, .int, .int): return AnyChartContent(AreaMark(xStart: node.plottable(0, as: Double.self), xEnd: node.plottable(1, as: Double.self), y: node.plottable(2, as: Int.self), series: node.plottable(3, as: Int.self)))
    case (.double, .int, .double): return AnyChartContent(AreaMark(xStart: node.plottable(0, as: Double.self), xEnd: node.plottable(1, as: Double.self), y: node.plottable(2, as: Int.self), series: node.plottable(3, as: Double.self)))
    case (.double, .double, .string): return AnyChartContent(AreaMark(xStart: node.plottable(0, as: Double.self), xEnd: node.plottable(1, as: Double.self), y: node.plottable(2, as: Double.self), series: node.plottable(3, as: String.self)))
    case (.double, .double, .int): return AnyChartContent(AreaMark(xStart: node.plottable(0, as: Double.self), xEnd: node.plottable(1, as: Double.self), y: node.plottable(2, as: Double.self), series: node.plottable(3, as: Int.self)))
    default: return AnyChartContent(AreaMark(xStart: node.plottable(0, as: Double.self), xEnd: node.plottable(1, as: Double.self), y: node.plottable(2, as: Double.self), series: node.plottable(3, as: Double.self)))
    }
}

@MainActor @inline(never)
private func chart12(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch (node.plottableKind(0), node.plottableKind(1)) {
    case (.string, .string): return AnyChartContent(BarMark(x: node.plottable(0, as: String.self), y: node.plottable(1, as: String.self), width: (valueArgument_MarkDimension(node.argumentValue(2), tokens) ?? .automatic), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(4), tokens) ?? .standard)))
    case (.string, .int): return AnyChartContent(BarMark(x: node.plottable(0, as: String.self), y: node.plottable(1, as: Int.self), width: (valueArgument_MarkDimension(node.argumentValue(2), tokens) ?? .automatic), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(4), tokens) ?? .standard)))
    case (.string, .double): return AnyChartContent(BarMark(x: node.plottable(0, as: String.self), y: node.plottable(1, as: Double.self), width: (valueArgument_MarkDimension(node.argumentValue(2), tokens) ?? .automatic), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(4), tokens) ?? .standard)))
    case (.int, .string): return AnyChartContent(BarMark(x: node.plottable(0, as: Int.self), y: node.plottable(1, as: String.self), width: (valueArgument_MarkDimension(node.argumentValue(2), tokens) ?? .automatic), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(4), tokens) ?? .standard)))
    case (.int, .int): return AnyChartContent(BarMark(x: node.plottable(0, as: Int.self), y: node.plottable(1, as: Int.self), width: (valueArgument_MarkDimension(node.argumentValue(2), tokens) ?? .automatic), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(4), tokens) ?? .standard)))
    case (.int, .double): return AnyChartContent(BarMark(x: node.plottable(0, as: Int.self), y: node.plottable(1, as: Double.self), width: (valueArgument_MarkDimension(node.argumentValue(2), tokens) ?? .automatic), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(4), tokens) ?? .standard)))
    case (.double, .string): return AnyChartContent(BarMark(x: node.plottable(0, as: Double.self), y: node.plottable(1, as: String.self), width: (valueArgument_MarkDimension(node.argumentValue(2), tokens) ?? .automatic), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(4), tokens) ?? .standard)))
    case (.double, .int): return AnyChartContent(BarMark(x: node.plottable(0, as: Double.self), y: node.plottable(1, as: Int.self), width: (valueArgument_MarkDimension(node.argumentValue(2), tokens) ?? .automatic), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(4), tokens) ?? .standard)))
    default: return AnyChartContent(BarMark(x: node.plottable(0, as: Double.self), y: node.plottable(1, as: Double.self), width: (valueArgument_MarkDimension(node.argumentValue(2), tokens) ?? .automatic), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(4), tokens) ?? .standard)))
    }
}

@MainActor @inline(never)
private func chart13(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch (node.plottableKind(0)) {
    case (.string): return AnyChartContent(BarMark(x: node.plottable(0, as: String.self), yStart: node.cgFloat(1), yEnd: node.cgFloat(2), width: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(4), tokens) ?? .standard)))
    case (.int): return AnyChartContent(BarMark(x: node.plottable(0, as: Int.self), yStart: node.cgFloat(1), yEnd: node.cgFloat(2), width: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(4), tokens) ?? .standard)))
    default: return AnyChartContent(BarMark(x: node.plottable(0, as: Double.self), yStart: node.cgFloat(1), yEnd: node.cgFloat(2), width: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(4), tokens) ?? .standard)))
    }
}

@MainActor @inline(never)
private func chart14(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch (node.plottableKind(0), node.plottableKind(1)) {
    case (.string, .string): return AnyChartContent(BarMark(x: node.plottable(0, as: String.self), yStart: node.plottable(1, as: String.self), yEnd: node.plottable(2, as: String.self), width: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    case (.string, .int): return AnyChartContent(BarMark(x: node.plottable(0, as: String.self), yStart: node.plottable(1, as: Int.self), yEnd: node.plottable(2, as: Int.self), width: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    case (.string, .double): return AnyChartContent(BarMark(x: node.plottable(0, as: String.self), yStart: node.plottable(1, as: Double.self), yEnd: node.plottable(2, as: Double.self), width: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    case (.int, .string): return AnyChartContent(BarMark(x: node.plottable(0, as: Int.self), yStart: node.plottable(1, as: String.self), yEnd: node.plottable(2, as: String.self), width: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    case (.int, .int): return AnyChartContent(BarMark(x: node.plottable(0, as: Int.self), yStart: node.plottable(1, as: Int.self), yEnd: node.plottable(2, as: Int.self), width: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    case (.int, .double): return AnyChartContent(BarMark(x: node.plottable(0, as: Int.self), yStart: node.plottable(1, as: Double.self), yEnd: node.plottable(2, as: Double.self), width: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    case (.double, .string): return AnyChartContent(BarMark(x: node.plottable(0, as: Double.self), yStart: node.plottable(1, as: String.self), yEnd: node.plottable(2, as: String.self), width: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    case (.double, .int): return AnyChartContent(BarMark(x: node.plottable(0, as: Double.self), yStart: node.plottable(1, as: Int.self), yEnd: node.plottable(2, as: Int.self), width: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    default: return AnyChartContent(BarMark(x: node.plottable(0, as: Double.self), yStart: node.plottable(1, as: Double.self), yEnd: node.plottable(2, as: Double.self), width: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    }
}

@MainActor @inline(never)
private func chart15(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch (node.plottableKind(2)) {
    case (.string): return AnyChartContent(BarMark(xStart: node.cgFloat(0), xEnd: node.cgFloat(1), y: node.plottable(2, as: String.self), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(4), tokens) ?? .standard)))
    case (.int): return AnyChartContent(BarMark(xStart: node.cgFloat(0), xEnd: node.cgFloat(1), y: node.plottable(2, as: Int.self), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(4), tokens) ?? .standard)))
    default: return AnyChartContent(BarMark(xStart: node.cgFloat(0), xEnd: node.cgFloat(1), y: node.plottable(2, as: Double.self), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(4), tokens) ?? .standard)))
    }
}

@MainActor @inline(never)
private func chart16(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch (node.plottableKind(2)) {
    case (.string): return AnyChartContent(BarMark(xStart: node.cgFloat(0), xEnd: node.cgFloat(1), yStart: node.plottable(2, as: String.self), yEnd: node.plottable(3, as: String.self)))
    case (.int): return AnyChartContent(BarMark(xStart: node.cgFloat(0), xEnd: node.cgFloat(1), yStart: node.plottable(2, as: Int.self), yEnd: node.plottable(3, as: Int.self)))
    default: return AnyChartContent(BarMark(xStart: node.cgFloat(0), xEnd: node.cgFloat(1), yStart: node.plottable(2, as: Double.self), yEnd: node.plottable(3, as: Double.self)))
    }
}

@MainActor @inline(never)
private func chart17(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch (node.plottableKind(0), node.plottableKind(2)) {
    case (.string, .string): return AnyChartContent(BarMark(xStart: node.plottable(0, as: String.self), xEnd: node.plottable(1, as: String.self), y: node.plottable(2, as: String.self), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    case (.string, .int): return AnyChartContent(BarMark(xStart: node.plottable(0, as: String.self), xEnd: node.plottable(1, as: String.self), y: node.plottable(2, as: Int.self), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    case (.string, .double): return AnyChartContent(BarMark(xStart: node.plottable(0, as: String.self), xEnd: node.plottable(1, as: String.self), y: node.plottable(2, as: Double.self), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    case (.int, .string): return AnyChartContent(BarMark(xStart: node.plottable(0, as: Int.self), xEnd: node.plottable(1, as: Int.self), y: node.plottable(2, as: String.self), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    case (.int, .int): return AnyChartContent(BarMark(xStart: node.plottable(0, as: Int.self), xEnd: node.plottable(1, as: Int.self), y: node.plottable(2, as: Int.self), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    case (.int, .double): return AnyChartContent(BarMark(xStart: node.plottable(0, as: Int.self), xEnd: node.plottable(1, as: Int.self), y: node.plottable(2, as: Double.self), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    case (.double, .string): return AnyChartContent(BarMark(xStart: node.plottable(0, as: Double.self), xEnd: node.plottable(1, as: Double.self), y: node.plottable(2, as: String.self), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    case (.double, .int): return AnyChartContent(BarMark(xStart: node.plottable(0, as: Double.self), xEnd: node.plottable(1, as: Double.self), y: node.plottable(2, as: Int.self), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    default: return AnyChartContent(BarMark(xStart: node.plottable(0, as: Double.self), xEnd: node.plottable(1, as: Double.self), y: node.plottable(2, as: Double.self), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    }
}

@MainActor @inline(never)
private func chart18(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch (node.plottableKind(0)) {
    case (.string): return AnyChartContent(BarMark(xStart: node.plottable(0, as: String.self), xEnd: node.plottable(1, as: String.self), yStart: node.cgFloat(2), yEnd: node.cgFloat(3)))
    case (.int): return AnyChartContent(BarMark(xStart: node.plottable(0, as: Int.self), xEnd: node.plottable(1, as: Int.self), yStart: node.cgFloat(2), yEnd: node.cgFloat(3)))
    default: return AnyChartContent(BarMark(xStart: node.plottable(0, as: Double.self), xEnd: node.plottable(1, as: Double.self), yStart: node.cgFloat(2), yEnd: node.cgFloat(3)))
    }
}

@MainActor @inline(never)
private func view19(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Button((node.key(0) ?? LocalizedStringKey("")), action: { tokens.perform(node.action(1)) }))
}

@MainActor @inline(never)
private func view22(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Button((node.key(0) ?? LocalizedStringKey("")), role: valueArgument_ButtonRole(node.argumentValue(1), tokens), action: { tokens.perform(node.action(2)) }))
}

@MainActor @inline(never)
private func view25(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Button((node.resource(0) ?? LocalizedStringResource(stringLiteral: "")), action: { tokens.perform(node.action(1)) }))
}

@MainActor @inline(never)
private func view28(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Button((node.resource(0) ?? LocalizedStringResource(stringLiteral: "")), role: valueArgument_ButtonRole(node.argumentValue(1), tokens), action: { tokens.perform(node.action(2)) }))
}

@MainActor @inline(never)
private func view31(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Button((node.string(0) ?? ""), action: { tokens.perform(node.action(1)) }))
}

@MainActor @inline(never)
private func view34(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Button((node.string(0) ?? ""), role: valueArgument_ButtonRole(node.argumentValue(1), tokens), action: { tokens.perform(node.action(2)) }))
}

@MainActor @inline(never)
private func view38(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Button(action: { tokens.perform(node.action(0)) }, label: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view39(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Button(role: valueArgument_ButtonRole(node.argumentValue(0), tokens), action: { tokens.perform(node.action(1)) }, label: { ChildViews(nodes: node.views(2), tokens: tokens) }))
}

@MainActor @inline(never)
private func view40(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Capsule(style: (valueArgument_RoundedCornerStyle(node.argumentValue(0), tokens) ?? .continuous)))
}

@MainActor @inline(never)
private func view43(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Chart(content: { ChartChildren(nodes: node.views(0), tokens: tokens) }))
}

@MainActor @inline(never)
private func chart44(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    AnyChartContent(renderChartContent(node.view(0), tokens).accessibilityHidden((node.bool(1) ?? false)))
}

@MainActor @inline(never)
private func chart45(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    AnyChartContent(renderChartContent(node.view(0), tokens).accessibilityIdentifier((node.string(1) ?? "")))
}

@MainActor @inline(never)
private func chart46(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    AnyChartContent(renderChartContent(node.view(0), tokens).accessibilityLabel((node.key(1) ?? LocalizedStringKey(""))))
}

@MainActor @inline(never)
private func chart47(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    AnyChartContent(renderChartContent(node.view(0), tokens).accessibilityLabel((node.resource(1) ?? LocalizedStringResource(stringLiteral: ""))))
}

@MainActor @inline(never)
private func chart48(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    AnyChartContent(renderChartContent(node.view(0), tokens).accessibilityLabel((node.string(1) ?? "")))
}

@MainActor @inline(never)
private func chart50(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    AnyChartContent(renderChartContent(node.view(0), tokens).accessibilityValue((node.key(1) ?? LocalizedStringKey(""))))
}

@MainActor @inline(never)
private func chart51(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    AnyChartContent(renderChartContent(node.view(0), tokens).accessibilityValue((node.resource(1) ?? LocalizedStringResource(stringLiteral: ""))))
}

@MainActor @inline(never)
private func chart52(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    AnyChartContent(renderChartContent(node.view(0), tokens).accessibilityValue((node.string(1) ?? "")))
}

@MainActor @inline(never)
private func chart54(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    AnyChartContent(renderChartContent(node.view(0), tokens).alignsMarkStylesWithPlotArea((node.bool(1) ?? true)))
}

@MainActor @inline(never)
private func chart56(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    AnyChartContent(renderChartContent(node.view(0), tokens).annotation(position: (valueArgument_AnnotationPosition(node.argumentValue(1), tokens) ?? .automatic), alignment: (valueArgument_Alignment(node.argumentValue(2), tokens) ?? .center), spacing: node.cgFloat(3), content: { ChildViews(nodes: node.views(4), tokens: tokens) }))
}

@MainActor @inline(never)
private func chart58(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    AnyChartContent(renderChartContent(node.view(0), tokens).annotation(position: (valueArgument_AnnotationPosition(node.argumentValue(1), tokens) ?? .automatic), alignment: (valueArgument_Alignment(node.argumentValue(2), tokens) ?? .center), spacing: node.cgFloat(3), overflowResolution: (valueArgument_AnnotationOverflowResolution(node.argumentValue(4), tokens) ?? value_AnnotationOverflowResolution(0, tokens)), content: { ChildViews(nodes: node.views(5), tokens: tokens) }))
}

@MainActor @inline(never)
private func chart59(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    AnyChartContent(renderChartContent(node.view(0), tokens).blur(radius: (node.cgFloat(1) ?? 0)))
}

@MainActor @inline(never)
private func chart60(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    AnyChartContent(renderChartContent(node.view(0), tokens).clipShape(shapeArgument(node.view(1), tokens)))
}

@MainActor @inline(never)
private func chart61(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    AnyChartContent(renderChartContent(node.view(0), tokens).compositingLayer())
}

@MainActor @inline(never)
private func chart63(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    AnyChartContent(renderChartContent(node.view(0), tokens).cornerRadius((node.cgFloat(1) ?? 0), style: (valueArgument_RoundedCornerStyle(node.argumentValue(2), tokens) ?? .continuous)))
}

@MainActor @inline(never)
private func chart64(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    AnyChartContent(renderChartContent(node.view(0), tokens).foregroundStyle((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens))))
}

@MainActor @inline(never)
private func chart65(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch (node.plottableKind(1)) {
    case (.string): return AnyChartContent(renderChartContent(node.view(0), tokens).foregroundStyle(by: node.plottable(1, as: String.self)))
    case (.int): return AnyChartContent(renderChartContent(node.view(0), tokens).foregroundStyle(by: node.plottable(1, as: Int.self)))
    default: return AnyChartContent(renderChartContent(node.view(0), tokens).foregroundStyle(by: node.plottable(1, as: Double.self)))
    }
}

@MainActor @inline(never)
private func chart66(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    AnyChartContent(renderChartContent(node.view(0), tokens).interpolationMethod((valueArgument_InterpolationMethod(node.argumentValue(1), tokens) ?? value_InterpolationMethod(0, tokens))))
}

@MainActor @inline(never)
private func chart68(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch (node.plottableKind(1)) {
    case (.string): return AnyChartContent(renderChartContent(node.view(0), tokens).lineStyle(by: node.plottable(1, as: String.self)))
    case (.int): return AnyChartContent(renderChartContent(node.view(0), tokens).lineStyle(by: node.plottable(1, as: Int.self)))
    default: return AnyChartContent(renderChartContent(node.view(0), tokens).lineStyle(by: node.plottable(1, as: Double.self)))
    }
}

@MainActor @inline(never)
private func chart69(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    AnyChartContent(renderChartContent(node.view(0), tokens).mask(content: { ChartChildren(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func chart71(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    AnyChartContent(renderChartContent(node.view(0), tokens).offset(x: (node.cgFloat(1) ?? 0), y: (node.cgFloat(2) ?? 0)))
}

@MainActor @inline(never)
private func chart72(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    AnyChartContent(renderChartContent(node.view(0), tokens).offset(x: (node.cgFloat(1) ?? 0), yStart: (node.cgFloat(2) ?? 0), yEnd: (node.cgFloat(3) ?? 0)))
}

@MainActor @inline(never)
private func chart73(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    AnyChartContent(renderChartContent(node.view(0), tokens).offset(xStart: (node.cgFloat(1) ?? 0), xEnd: (node.cgFloat(2) ?? 0), y: (node.cgFloat(3) ?? 0)))
}

@MainActor @inline(never)
private func chart74(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    AnyChartContent(renderChartContent(node.view(0), tokens).offset(xStart: (node.cgFloat(1) ?? 0), xEnd: (node.cgFloat(2) ?? 0), yStart: (node.cgFloat(3) ?? 0), yEnd: (node.cgFloat(4) ?? 0)))
}

@MainActor @inline(never)
private func chart75(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    AnyChartContent(renderChartContent(node.view(0), tokens).opacity((node.double(1) ?? 0)))
}

@MainActor @inline(never)
private func chart76(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch (node.plottableKind(1)) {
    case (.string): return AnyChartContent(renderChartContent(node.view(0), tokens).position(by: node.plottable(1, as: String.self), axis: valueArgument_Axis(node.argumentValue(2), tokens), span: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    case (.int): return AnyChartContent(renderChartContent(node.view(0), tokens).position(by: node.plottable(1, as: Int.self), axis: valueArgument_Axis(node.argumentValue(2), tokens), span: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    default: return AnyChartContent(renderChartContent(node.view(0), tokens).position(by: node.plottable(1, as: Double.self), axis: valueArgument_Axis(node.argumentValue(2), tokens), span: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    }
}

@MainActor @inline(never)
private func chart77(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    AnyChartContent(renderChartContent(node.view(0), tokens).shadow(color: (valueArgument_Color(node.argumentValue(1), tokens) ?? Color(.sRGBLinear, white: 0, opacity: 0.33)), radius: (node.cgFloat(2) ?? 0), x: (node.cgFloat(3) ?? 0), y: (node.cgFloat(4) ?? 0)))
}

@MainActor @inline(never)
private func chart79(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch (node.plottableKind(1)) {
    case (.string): return AnyChartContent(renderChartContent(node.view(0), tokens).symbol(by: node.plottable(1, as: String.self)))
    case (.int): return AnyChartContent(renderChartContent(node.view(0), tokens).symbol(by: node.plottable(1, as: Int.self)))
    default: return AnyChartContent(renderChartContent(node.view(0), tokens).symbol(by: node.plottable(1, as: Double.self)))
    }
}

@MainActor @inline(never)
private func chart80(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    AnyChartContent(renderChartContent(node.view(0), tokens).symbol(symbol: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func chart81(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    AnyChartContent(renderChartContent(node.view(0), tokens).symbolSize((node.cgFloat(1) ?? 0)))
}

@MainActor @inline(never)
private func chart83(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch (node.plottableKind(1)) {
    case (.string): return AnyChartContent(renderChartContent(node.view(0), tokens).symbolSize(by: node.plottable(1, as: String.self)))
    case (.int): return AnyChartContent(renderChartContent(node.view(0), tokens).symbolSize(by: node.plottable(1, as: Int.self)))
    default: return AnyChartContent(renderChartContent(node.view(0), tokens).symbolSize(by: node.plottable(1, as: Double.self)))
    }
}

@MainActor @inline(never)
private func chart84(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    AnyChartContent(renderChartContent(node.view(0), tokens).zIndex((node.double(1) ?? 0)))
}

@MainActor @inline(never)
private func view85(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Circle())
}

@MainActor @inline(never)
private func view86(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Color((node.string(0) ?? "")))
}

@MainActor @inline(never)
private func value86(_ node: ViewNode, _ tokens: RenderContext) -> Color? {
    Color((node.string(0) ?? ""))
}

@MainActor @inline(never)
private func view88(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Color((valueArgument_Color_RGBColorSpace(node.argumentValue(0), tokens) ?? .sRGB), red: (node.double(1) ?? 0), green: (node.double(2) ?? 0), blue: (node.double(3) ?? 0), opacity: (node.double(4) ?? 1)))
}

@MainActor @inline(never)
private func value88(_ node: ViewNode, _ tokens: RenderContext) -> Color? {
    Color((valueArgument_Color_RGBColorSpace(node.argumentValue(0), tokens) ?? .sRGB), red: (node.double(1) ?? 0), green: (node.double(2) ?? 0), blue: (node.double(3) ?? 0), opacity: (node.double(4) ?? 1))
}

@MainActor @inline(never)
private func view89(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Color((valueArgument_Color_RGBColorSpace(node.argumentValue(0), tokens) ?? .sRGB), white: (node.double(1) ?? 0), opacity: (node.double(2) ?? 1)))
}

@MainActor @inline(never)
private func value89(_ node: ViewNode, _ tokens: RenderContext) -> Color? {
    Color((valueArgument_Color_RGBColorSpace(node.argumentValue(0), tokens) ?? .sRGB), white: (node.double(1) ?? 0), opacity: (node.double(2) ?? 1))
}

@MainActor @inline(never)
private func view90(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Color((valueArgument_ShapeStyleColor(node.argumentValue(0), tokens) ?? value_ShapeStyleColor(0, tokens))))
}

@MainActor @inline(never)
private func value90(_ node: ViewNode, _ tokens: RenderContext) -> Color? {
    Color((valueArgument_ShapeStyleColor(node.argumentValue(0), tokens) ?? value_ShapeStyleColor(0, tokens)))
}

@MainActor @inline(never)
private func view92(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Color(hue: (node.double(0) ?? 0), saturation: (node.double(1) ?? 0), brightness: (node.double(2) ?? 0), opacity: (node.double(3) ?? 1)))
}

@MainActor @inline(never)
private func value92(_ node: ViewNode, _ tokens: RenderContext) -> Color? {
    Color(hue: (node.double(0) ?? 0), saturation: (node.double(1) ?? 0), brightness: (node.double(2) ?? 0), opacity: (node.double(3) ?? 1))
}

@MainActor @inline(never)
private func value94(_ node: ViewNode, _ tokens: RenderContext) -> Color? {
    valueArgument_Color(node.argumentValue(0), tokens)?.opacity((node.double(1) ?? 0))
}

@MainActor @inline(never)
private func view95(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(ContainerRelativeShape())
}

@MainActor @inline(never)
private func view96(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(ControlGroup((node.key(0) ?? LocalizedStringKey("")), content: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view98(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(ControlGroup((node.key(0) ?? LocalizedStringKey("")), systemImage: (node.string(1) ?? ""), content: { ChildViews(nodes: node.views(2), tokens: tokens) }))
}

@MainActor @inline(never)
private func view99(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(ControlGroup((node.resource(0) ?? LocalizedStringResource(stringLiteral: "")), content: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view101(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(ControlGroup((node.resource(0) ?? LocalizedStringResource(stringLiteral: "")), systemImage: (node.string(1) ?? ""), content: { ChildViews(nodes: node.views(2), tokens: tokens) }))
}

@MainActor @inline(never)
private func view102(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(ControlGroup((node.string(0) ?? ""), content: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view104(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(ControlGroup((node.string(0) ?? ""), systemImage: (node.string(1) ?? ""), content: { ChildViews(nodes: node.views(2), tokens: tokens) }))
}

@MainActor @inline(never)
private func view106(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(ControlGroup(content: { ChildViews(nodes: node.views(0), tokens: tokens) }))
}

@MainActor @inline(never)
private func view107(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(ControlGroup(content: { ChildViews(nodes: node.views(0), tokens: tokens) }, label: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view108(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(DisclosureGroup((node.key(0) ?? LocalizedStringKey("")), content: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view110(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(DisclosureGroup((node.resource(0) ?? LocalizedStringResource(stringLiteral: "")), content: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view112(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(DisclosureGroup((node.string(0) ?? ""), content: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view114(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(DisclosureGroup(content: { ChildViews(nodes: node.views(0), tokens: tokens) }, label: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view116(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Divider())
}

@MainActor @inline(never)
private func view117(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Ellipse())
}

@MainActor @inline(never)
private func view118(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(EmptyView())
}

@MainActor @inline(never)
private func value119(_ node: ViewNode, _ tokens: RenderContext) -> Font? {
    valueArgument_Font(node.argumentValue(0), tokens)?.bold()
}

@MainActor @inline(never)
private func value120(_ node: ViewNode, _ tokens: RenderContext) -> Font? {
    Font.custom((node.string(0) ?? ""), fixedSize: (node.cgFloat(1) ?? 0))
}

@MainActor @inline(never)
private func value121(_ node: ViewNode, _ tokens: RenderContext) -> Font? {
    Font.custom((node.string(0) ?? ""), size: (node.cgFloat(1) ?? 0))
}

@MainActor @inline(never)
private func value122(_ node: ViewNode, _ tokens: RenderContext) -> Font? {
    Font.custom((node.string(0) ?? ""), size: (node.cgFloat(1) ?? 0), relativeTo: (valueArgument_Font_TextStyle(node.argumentValue(2), tokens) ?? value_Font_TextStyle(0, tokens)))
}

@MainActor @inline(never)
private func value123(_ node: ViewNode, _ tokens: RenderContext) -> Font? {
    valueArgument_Font(node.argumentValue(0), tokens)?.italic()
}

@MainActor @inline(never)
private func value124(_ node: ViewNode, _ tokens: RenderContext) -> Font? {
    valueArgument_Font(node.argumentValue(0), tokens)?.leading((valueArgument_Font_Leading(node.argumentValue(1), tokens) ?? value_Font_Leading(0, tokens)))
}

@MainActor @inline(never)
private func value125(_ node: ViewNode, _ tokens: RenderContext) -> Font? {
    valueArgument_Font(node.argumentValue(0), tokens)?.lowercaseSmallCaps()
}

@MainActor @inline(never)
private func value126(_ node: ViewNode, _ tokens: RenderContext) -> Font? {
    valueArgument_Font(node.argumentValue(0), tokens)?.monospaced()
}

@MainActor @inline(never)
private func value127(_ node: ViewNode, _ tokens: RenderContext) -> Font? {
    valueArgument_Font(node.argumentValue(0), tokens)?.monospacedDigit()
}

@MainActor @inline(never)
private func value128(_ node: ViewNode, _ tokens: RenderContext) -> Font? {
    valueArgument_Font(node.argumentValue(0), tokens)?.smallCaps()
}

@MainActor @inline(never)
private func value129(_ node: ViewNode, _ tokens: RenderContext) -> Font? {
    Font.system((valueArgument_Font_TextStyle(node.argumentValue(0), tokens) ?? value_Font_TextStyle(0, tokens)), design: (valueArgument_Font_Design(node.argumentValue(1), tokens) ?? .default))
}

@MainActor @inline(never)
private func value130(_ node: ViewNode, _ tokens: RenderContext) -> Font? {
    Font.system((valueArgument_Font_TextStyle(node.argumentValue(0), tokens) ?? value_Font_TextStyle(0, tokens)), design: valueArgument_Font_Design(node.argumentValue(1), tokens), weight: valueArgument_Font_Weight(node.argumentValue(2), tokens))
}

@MainActor @inline(never)
private func value131(_ node: ViewNode, _ tokens: RenderContext) -> Font? {
    Font.system(size: (node.cgFloat(0) ?? 0), weight: (valueArgument_Font_Weight(node.argumentValue(1), tokens) ?? .regular), design: (valueArgument_Font_Design(node.argumentValue(2), tokens) ?? .default))
}

@MainActor @inline(never)
private func value132(_ node: ViewNode, _ tokens: RenderContext) -> Font? {
    Font.system(size: (node.cgFloat(0) ?? 0), weight: valueArgument_Font_Weight(node.argumentValue(1), tokens), design: valueArgument_Font_Design(node.argumentValue(2), tokens))
}

@MainActor @inline(never)
private func value133(_ node: ViewNode, _ tokens: RenderContext) -> Font? {
    valueArgument_Font(node.argumentValue(0), tokens)?.uppercaseSmallCaps()
}

@MainActor @inline(never)
private func value134(_ node: ViewNode, _ tokens: RenderContext) -> Font? {
    valueArgument_Font(node.argumentValue(0), tokens)?.weight((valueArgument_Font_Weight(node.argumentValue(1), tokens) ?? value_Font_Weight(0, tokens)))
}

@MainActor @inline(never)
private func value135(_ node: ViewNode, _ tokens: RenderContext) -> Font? {
    valueArgument_Font(node.argumentValue(0), tokens)?.width((valueArgument_Font_Width(node.argumentValue(1), tokens) ?? value_Font_Width(0, tokens)))
}

@MainActor @inline(never)
private func view137(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Form(content: { ChildViews(nodes: node.views(0), tokens: tokens) }))
}

@MainActor @inline(never)
private func view138(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Gauge(value: (node.double(0) ?? 0), in: (node.doubleRange(1) ?? 0...1), label: { ChildViews(nodes: node.views(2), tokens: tokens) }))
}

@MainActor @inline(never)
private func view139(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Gauge(value: (node.double(0) ?? 0), in: (node.doubleRange(1) ?? 0...1), label: { ChildViews(nodes: node.views(2), tokens: tokens) }, currentValueLabel: { ChildViews(nodes: node.views(3), tokens: tokens) }))
}

@MainActor @inline(never)
private func view140(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Gauge(value: (node.double(0) ?? 0), in: (node.doubleRange(1) ?? 0...1), label: { ChildViews(nodes: node.views(2), tokens: tokens) }, currentValueLabel: { ChildViews(nodes: node.views(3), tokens: tokens) }, markedValueLabels: { ChildViews(nodes: node.views(4), tokens: tokens) }))
}

@MainActor @inline(never)
private func view141(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Gauge(value: (node.double(0) ?? 0), in: (node.doubleRange(1) ?? 0...1), label: { ChildViews(nodes: node.views(2), tokens: tokens) }, currentValueLabel: { ChildViews(nodes: node.views(3), tokens: tokens) }, minimumValueLabel: { ChildViews(nodes: node.views(4), tokens: tokens) }, maximumValueLabel: { ChildViews(nodes: node.views(5), tokens: tokens) }))
}

@MainActor @inline(never)
private func view142(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Gauge(value: (node.double(0) ?? 0), in: (node.doubleRange(1) ?? 0...1), label: { ChildViews(nodes: node.views(2), tokens: tokens) }, currentValueLabel: { ChildViews(nodes: node.views(3), tokens: tokens) }, minimumValueLabel: { ChildViews(nodes: node.views(4), tokens: tokens) }, maximumValueLabel: { ChildViews(nodes: node.views(5), tokens: tokens) }, markedValueLabels: { ChildViews(nodes: node.views(6), tokens: tokens) }))
}

@MainActor @inline(never)
private func view143(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Grid(alignment: (valueArgument_Alignment(node.argumentValue(0), tokens) ?? .center), horizontalSpacing: node.cgFloat(1), verticalSpacing: node.cgFloat(2), content: { ChildViews(nodes: node.views(3), tokens: tokens) }))
}

@MainActor @inline(never)
private func view144(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(GridRow(alignment: valueArgument_VerticalAlignment(node.argumentValue(0), tokens), content: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view145(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Group(content: { ChildViews(nodes: node.views(0), tokens: tokens) }))
}

@MainActor @inline(never)
private func view146(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(GroupBox((node.key(0) ?? LocalizedStringKey("")), content: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view147(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(GroupBox((node.resource(0) ?? LocalizedStringResource(stringLiteral: "")), content: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view148(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(GroupBox((node.string(0) ?? ""), content: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view150(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(GroupBox(content: { ChildViews(nodes: node.views(0), tokens: tokens) }))
}

@MainActor @inline(never)
private func view151(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(GroupBox(content: { ChildViews(nodes: node.views(0), tokens: tokens) }, label: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view153(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(HStack(alignment: (valueArgument_VerticalAlignment(node.argumentValue(0), tokens) ?? .center), spacing: node.cgFloat(1), content: { ChildViews(nodes: node.views(2), tokens: tokens) }))
}

@MainActor @inline(never)
private func view154(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Image((node.string(0) ?? "")))
}

@MainActor @inline(never)
private func view156(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Image((node.string(0) ?? ""), variableValue: node.double(1)))
}

@MainActor @inline(never)
private func view162(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Image(decorative: (node.string(0) ?? "")))
}

@MainActor @inline(never)
private func view163(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Image(decorative: (node.string(0) ?? ""), variableValue: node.double(1)))
}

@MainActor @inline(never)
private func view167(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Image(systemName: (node.string(0) ?? "")))
}

@MainActor @inline(never)
private func view168(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Image(systemName: (node.string(0) ?? ""), variableValue: node.double(1)))
}

@MainActor @inline(never)
private func view169(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    let shape = node.view(0)
    switch shape.api {
    case 40: return AnyView(shape40(shape, tokens).strokeBorder((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 85: return AnyView(shape85(shape, tokens).strokeBorder((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 95: return AnyView(shape95(shape, tokens).strokeBorder((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 117: return AnyView(shape117(shape, tokens).strokeBorder((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 289: return AnyView(shape289(shape, tokens).strokeBorder((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 299: return AnyView(shape299(shape, tokens).strokeBorder((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 468: return AnyView(shape468(shape, tokens).strokeBorder((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    default: return AnyView(EmptyView())
    }
}

@MainActor @inline(never)
private func view171(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    let shape = node.view(0)
    switch shape.api {
    case 40: return AnyView(shape40(shape, tokens).strokeBorder((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? AnyShapeStyle(.foreground)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 85: return AnyView(shape85(shape, tokens).strokeBorder((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? AnyShapeStyle(.foreground)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 95: return AnyView(shape95(shape, tokens).strokeBorder((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? AnyShapeStyle(.foreground)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 117: return AnyView(shape117(shape, tokens).strokeBorder((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? AnyShapeStyle(.foreground)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 289: return AnyView(shape289(shape, tokens).strokeBorder((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? AnyShapeStyle(.foreground)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 299: return AnyView(shape299(shape, tokens).strokeBorder((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? AnyShapeStyle(.foreground)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 468: return AnyView(shape468(shape, tokens).strokeBorder((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? AnyShapeStyle(.foreground)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    default: return AnyView(EmptyView())
    }
}

@MainActor @inline(never)
private func view173(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    let shape = node.view(0)
    switch shape.api {
    case 40: return AnyView(shape40(shape, tokens).strokeBorder(lineWidth: (node.cgFloat(1) ?? 1), antialiased: (node.bool(2) ?? true)))
    case 85: return AnyView(shape85(shape, tokens).strokeBorder(lineWidth: (node.cgFloat(1) ?? 1), antialiased: (node.bool(2) ?? true)))
    case 95: return AnyView(shape95(shape, tokens).strokeBorder(lineWidth: (node.cgFloat(1) ?? 1), antialiased: (node.bool(2) ?? true)))
    case 117: return AnyView(shape117(shape, tokens).strokeBorder(lineWidth: (node.cgFloat(1) ?? 1), antialiased: (node.bool(2) ?? true)))
    case 289: return AnyView(shape289(shape, tokens).strokeBorder(lineWidth: (node.cgFloat(1) ?? 1), antialiased: (node.bool(2) ?? true)))
    case 299: return AnyView(shape299(shape, tokens).strokeBorder(lineWidth: (node.cgFloat(1) ?? 1), antialiased: (node.bool(2) ?? true)))
    case 468: return AnyView(shape468(shape, tokens).strokeBorder(lineWidth: (node.cgFloat(1) ?? 1), antialiased: (node.bool(2) ?? true)))
    default: return AnyView(EmptyView())
    }
}

@MainActor @inline(never)
private func view175(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Label((node.key(0) ?? LocalizedStringKey("")), image: (node.string(1) ?? "")))
}

@MainActor @inline(never)
private func view177(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Label((node.key(0) ?? LocalizedStringKey("")), systemImage: (node.string(1) ?? "")))
}

@MainActor @inline(never)
private func view178(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Label((node.resource(0) ?? LocalizedStringResource(stringLiteral: "")), image: (node.string(1) ?? "")))
}

@MainActor @inline(never)
private func view180(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Label((node.resource(0) ?? LocalizedStringResource(stringLiteral: "")), systemImage: (node.string(1) ?? "")))
}

@MainActor @inline(never)
private func view181(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Label((node.string(0) ?? ""), image: (node.string(1) ?? "")))
}

@MainActor @inline(never)
private func view183(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Label((node.string(0) ?? ""), systemImage: (node.string(1) ?? "")))
}

@MainActor @inline(never)
private func view185(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Label(title: { ChildViews(nodes: node.views(0), tokens: tokens) }, icon: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view186(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(LabeledContent((node.key(0) ?? LocalizedStringKey("")), content: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view187(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(LabeledContent((node.key(0) ?? LocalizedStringKey("")), value: (node.string(1) ?? "")))
}

@MainActor @inline(never)
private func view189(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(LabeledContent((node.string(0) ?? ""), content: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view190(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(LabeledContent((node.string(0) ?? ""), value: (node.string(1) ?? "")))
}

@MainActor @inline(never)
private func view193(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(LabeledContent(content: { ChildViews(nodes: node.views(0), tokens: tokens) }, label: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view194(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(LazyHStack(alignment: (valueArgument_VerticalAlignment(node.argumentValue(0), tokens) ?? .center), spacing: node.cgFloat(1), pinnedViews: (valueArgument_PinnedScrollableViews(node.argumentValue(2), tokens) ?? .init()), content: { ChildViews(nodes: node.views(3), tokens: tokens) }))
}

@MainActor @inline(never)
private func view195(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(LazyVStack(alignment: (valueArgument_HorizontalAlignment(node.argumentValue(0), tokens) ?? .center), spacing: node.cgFloat(1), pinnedViews: (valueArgument_PinnedScrollableViews(node.argumentValue(2), tokens) ?? .init()), content: { ChildViews(nodes: node.views(3), tokens: tokens) }))
}

@MainActor @inline(never)
private func chart196(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch (node.plottableKind(0), node.plottableKind(1)) {
    case (.string, .string): return AnyChartContent(LineMark(x: node.plottable(0, as: String.self), y: node.plottable(1, as: String.self)))
    case (.string, .int): return AnyChartContent(LineMark(x: node.plottable(0, as: String.self), y: node.plottable(1, as: Int.self)))
    case (.string, .double): return AnyChartContent(LineMark(x: node.plottable(0, as: String.self), y: node.plottable(1, as: Double.self)))
    case (.int, .string): return AnyChartContent(LineMark(x: node.plottable(0, as: Int.self), y: node.plottable(1, as: String.self)))
    case (.int, .int): return AnyChartContent(LineMark(x: node.plottable(0, as: Int.self), y: node.plottable(1, as: Int.self)))
    case (.int, .double): return AnyChartContent(LineMark(x: node.plottable(0, as: Int.self), y: node.plottable(1, as: Double.self)))
    case (.double, .string): return AnyChartContent(LineMark(x: node.plottable(0, as: Double.self), y: node.plottable(1, as: String.self)))
    case (.double, .int): return AnyChartContent(LineMark(x: node.plottable(0, as: Double.self), y: node.plottable(1, as: Int.self)))
    default: return AnyChartContent(LineMark(x: node.plottable(0, as: Double.self), y: node.plottable(1, as: Double.self)))
    }
}

@MainActor @inline(never)
private func chart197(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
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
    case (.int, .string, .string): return AnyChartContent(LineMark(x: node.plottable(0, as: Int.self), y: node.plottable(1, as: String.self), series: node.plottable(2, as: String.self)))
    case (.int, .string, .int): return AnyChartContent(LineMark(x: node.plottable(0, as: Int.self), y: node.plottable(1, as: String.self), series: node.plottable(2, as: Int.self)))
    case (.int, .string, .double): return AnyChartContent(LineMark(x: node.plottable(0, as: Int.self), y: node.plottable(1, as: String.self), series: node.plottable(2, as: Double.self)))
    case (.int, .int, .string): return AnyChartContent(LineMark(x: node.plottable(0, as: Int.self), y: node.plottable(1, as: Int.self), series: node.plottable(2, as: String.self)))
    case (.int, .int, .int): return AnyChartContent(LineMark(x: node.plottable(0, as: Int.self), y: node.plottable(1, as: Int.self), series: node.plottable(2, as: Int.self)))
    case (.int, .int, .double): return AnyChartContent(LineMark(x: node.plottable(0, as: Int.self), y: node.plottable(1, as: Int.self), series: node.plottable(2, as: Double.self)))
    case (.int, .double, .string): return AnyChartContent(LineMark(x: node.plottable(0, as: Int.self), y: node.plottable(1, as: Double.self), series: node.plottable(2, as: String.self)))
    case (.int, .double, .int): return AnyChartContent(LineMark(x: node.plottable(0, as: Int.self), y: node.plottable(1, as: Double.self), series: node.plottable(2, as: Int.self)))
    case (.int, .double, .double): return AnyChartContent(LineMark(x: node.plottable(0, as: Int.self), y: node.plottable(1, as: Double.self), series: node.plottable(2, as: Double.self)))
    case (.double, .string, .string): return AnyChartContent(LineMark(x: node.plottable(0, as: Double.self), y: node.plottable(1, as: String.self), series: node.plottable(2, as: String.self)))
    case (.double, .string, .int): return AnyChartContent(LineMark(x: node.plottable(0, as: Double.self), y: node.plottable(1, as: String.self), series: node.plottable(2, as: Int.self)))
    case (.double, .string, .double): return AnyChartContent(LineMark(x: node.plottable(0, as: Double.self), y: node.plottable(1, as: String.self), series: node.plottable(2, as: Double.self)))
    case (.double, .int, .string): return AnyChartContent(LineMark(x: node.plottable(0, as: Double.self), y: node.plottable(1, as: Int.self), series: node.plottable(2, as: String.self)))
    case (.double, .int, .int): return AnyChartContent(LineMark(x: node.plottable(0, as: Double.self), y: node.plottable(1, as: Int.self), series: node.plottable(2, as: Int.self)))
    case (.double, .int, .double): return AnyChartContent(LineMark(x: node.plottable(0, as: Double.self), y: node.plottable(1, as: Int.self), series: node.plottable(2, as: Double.self)))
    case (.double, .double, .string): return AnyChartContent(LineMark(x: node.plottable(0, as: Double.self), y: node.plottable(1, as: Double.self), series: node.plottable(2, as: String.self)))
    case (.double, .double, .int): return AnyChartContent(LineMark(x: node.plottable(0, as: Double.self), y: node.plottable(1, as: Double.self), series: node.plottable(2, as: Int.self)))
    default: return AnyChartContent(LineMark(x: node.plottable(0, as: Double.self), y: node.plottable(1, as: Double.self), series: node.plottable(2, as: Double.self)))
    }
}

@MainActor @inline(never)
private func view227(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(List(content: { ChildViews(nodes: node.views(0), tokens: tokens) }))
}

@MainActor @inline(never)
private func view230(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Menu((node.key(0) ?? LocalizedStringKey("")), content: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view236(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Menu((node.resource(0) ?? LocalizedStringResource(stringLiteral: "")), content: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view242(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Menu((node.string(0) ?? ""), content: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view247(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Menu(content: { ChildViews(nodes: node.views(0), tokens: tokens) }, label: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view249(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(MenuButton((node.key(0) ?? LocalizedStringKey("")), content: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view250(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(MenuButton((node.string(0) ?? ""), content: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view253(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(NavigationLink((node.key(0) ?? LocalizedStringKey("")), destination: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view255(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(NavigationLink((node.resource(0) ?? LocalizedStringResource(stringLiteral: "")), destination: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view258(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(NavigationLink((node.string(0) ?? ""), destination: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view261(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(NavigationLink(destination: { ChildViews(nodes: node.views(0), tokens: tokens) }, label: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view264(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(NavigationStack(root: { ChildViews(nodes: node.views(0), tokens: tokens) }))
}

@MainActor @inline(never)
private func view265(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Path())
}

@MainActor @inline(never)
private func chart271(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch (node.plottableKind(1)) {
    case (.string): return AnyChartContent(PointMark(x: node.cgFloat(0), y: node.plottable(1, as: String.self)))
    case (.int): return AnyChartContent(PointMark(x: node.cgFloat(0), y: node.plottable(1, as: Int.self)))
    default: return AnyChartContent(PointMark(x: node.cgFloat(0), y: node.plottable(1, as: Double.self)))
    }
}

@MainActor @inline(never)
private func chart272(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch (node.plottableKind(0)) {
    case (.string): return AnyChartContent(PointMark(x: node.plottable(0, as: String.self), y: node.cgFloat(1)))
    case (.int): return AnyChartContent(PointMark(x: node.plottable(0, as: Int.self), y: node.cgFloat(1)))
    default: return AnyChartContent(PointMark(x: node.plottable(0, as: Double.self), y: node.cgFloat(1)))
    }
}

@MainActor @inline(never)
private func chart273(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch (node.plottableKind(0), node.plottableKind(1)) {
    case (.string, .string): return AnyChartContent(PointMark(x: node.plottable(0, as: String.self), y: node.plottable(1, as: String.self)))
    case (.string, .int): return AnyChartContent(PointMark(x: node.plottable(0, as: String.self), y: node.plottable(1, as: Int.self)))
    case (.string, .double): return AnyChartContent(PointMark(x: node.plottable(0, as: String.self), y: node.plottable(1, as: Double.self)))
    case (.int, .string): return AnyChartContent(PointMark(x: node.plottable(0, as: Int.self), y: node.plottable(1, as: String.self)))
    case (.int, .int): return AnyChartContent(PointMark(x: node.plottable(0, as: Int.self), y: node.plottable(1, as: Int.self)))
    case (.int, .double): return AnyChartContent(PointMark(x: node.plottable(0, as: Int.self), y: node.plottable(1, as: Double.self)))
    case (.double, .string): return AnyChartContent(PointMark(x: node.plottable(0, as: Double.self), y: node.plottable(1, as: String.self)))
    case (.double, .int): return AnyChartContent(PointMark(x: node.plottable(0, as: Double.self), y: node.plottable(1, as: Int.self)))
    default: return AnyChartContent(PointMark(x: node.plottable(0, as: Double.self), y: node.plottable(1, as: Double.self)))
    }
}

@MainActor @inline(never)
private func view274(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(ProgressView())
}

@MainActor @inline(never)
private func view275(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(ProgressView((node.key(0) ?? LocalizedStringKey(""))))
}

@MainActor @inline(never)
private func view276(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(ProgressView((node.key(0) ?? LocalizedStringKey("")), value: node.double(1), total: (node.double(2) ?? 1.0)))
}

@MainActor @inline(never)
private func view277(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(ProgressView((node.resource(0) ?? LocalizedStringResource(stringLiteral: ""))))
}

@MainActor @inline(never)
private func view278(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(ProgressView((node.resource(0) ?? LocalizedStringResource(stringLiteral: "")), value: node.double(1), total: (node.double(2) ?? 1.0)))
}

@MainActor @inline(never)
private func view279(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(ProgressView((node.string(0) ?? "")))
}

@MainActor @inline(never)
private func view280(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(ProgressView((node.string(0) ?? ""), value: node.double(1), total: (node.double(2) ?? 1.0)))
}

@MainActor @inline(never)
private func view282(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(ProgressView(label: { ChildViews(nodes: node.views(0), tokens: tokens) }))
}

@MainActor @inline(never)
private func view286(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(ProgressView(value: node.double(0), total: (node.double(1) ?? 1.0)))
}

@MainActor @inline(never)
private func view287(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(ProgressView(value: node.double(0), total: (node.double(1) ?? 1.0), label: { ChildViews(nodes: node.views(2), tokens: tokens) }))
}

@MainActor @inline(never)
private func view288(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(ProgressView(value: node.double(0), total: (node.double(1) ?? 1.0), label: { ChildViews(nodes: node.views(2), tokens: tokens) }, currentValueLabel: { ChildViews(nodes: node.views(3), tokens: tokens) }))
}

@MainActor @inline(never)
private func view289(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Rectangle())
}

@MainActor @inline(never)
private func chart290(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch (node.plottableKind(0), node.plottableKind(1)) {
    case (.string, .string): return AnyChartContent(RectangleMark(x: node.plottable(0, as: String.self), y: node.plottable(1, as: String.self), width: (valueArgument_MarkDimension(node.argumentValue(2), tokens) ?? .automatic), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    case (.string, .int): return AnyChartContent(RectangleMark(x: node.plottable(0, as: String.self), y: node.plottable(1, as: Int.self), width: (valueArgument_MarkDimension(node.argumentValue(2), tokens) ?? .automatic), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    case (.string, .double): return AnyChartContent(RectangleMark(x: node.plottable(0, as: String.self), y: node.plottable(1, as: Double.self), width: (valueArgument_MarkDimension(node.argumentValue(2), tokens) ?? .automatic), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    case (.int, .string): return AnyChartContent(RectangleMark(x: node.plottable(0, as: Int.self), y: node.plottable(1, as: String.self), width: (valueArgument_MarkDimension(node.argumentValue(2), tokens) ?? .automatic), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    case (.int, .int): return AnyChartContent(RectangleMark(x: node.plottable(0, as: Int.self), y: node.plottable(1, as: Int.self), width: (valueArgument_MarkDimension(node.argumentValue(2), tokens) ?? .automatic), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    case (.int, .double): return AnyChartContent(RectangleMark(x: node.plottable(0, as: Int.self), y: node.plottable(1, as: Double.self), width: (valueArgument_MarkDimension(node.argumentValue(2), tokens) ?? .automatic), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    case (.double, .string): return AnyChartContent(RectangleMark(x: node.plottable(0, as: Double.self), y: node.plottable(1, as: String.self), width: (valueArgument_MarkDimension(node.argumentValue(2), tokens) ?? .automatic), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    case (.double, .int): return AnyChartContent(RectangleMark(x: node.plottable(0, as: Double.self), y: node.plottable(1, as: Int.self), width: (valueArgument_MarkDimension(node.argumentValue(2), tokens) ?? .automatic), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    default: return AnyChartContent(RectangleMark(x: node.plottable(0, as: Double.self), y: node.plottable(1, as: Double.self), width: (valueArgument_MarkDimension(node.argumentValue(2), tokens) ?? .automatic), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    }
}

@MainActor @inline(never)
private func chart291(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch (node.plottableKind(0)) {
    case (.string): return AnyChartContent(RectangleMark(x: node.plottable(0, as: String.self), yStart: node.cgFloat(1), yEnd: node.cgFloat(2), width: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    case (.int): return AnyChartContent(RectangleMark(x: node.plottable(0, as: Int.self), yStart: node.cgFloat(1), yEnd: node.cgFloat(2), width: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    default: return AnyChartContent(RectangleMark(x: node.plottable(0, as: Double.self), yStart: node.cgFloat(1), yEnd: node.cgFloat(2), width: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    }
}

@MainActor @inline(never)
private func chart292(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch (node.plottableKind(0), node.plottableKind(1)) {
    case (.string, .string): return AnyChartContent(RectangleMark(x: node.plottable(0, as: String.self), yStart: node.plottable(1, as: String.self), yEnd: node.plottable(2, as: String.self), width: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    case (.string, .int): return AnyChartContent(RectangleMark(x: node.plottable(0, as: String.self), yStart: node.plottable(1, as: Int.self), yEnd: node.plottable(2, as: Int.self), width: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    case (.string, .double): return AnyChartContent(RectangleMark(x: node.plottable(0, as: String.self), yStart: node.plottable(1, as: Double.self), yEnd: node.plottable(2, as: Double.self), width: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    case (.int, .string): return AnyChartContent(RectangleMark(x: node.plottable(0, as: Int.self), yStart: node.plottable(1, as: String.self), yEnd: node.plottable(2, as: String.self), width: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    case (.int, .int): return AnyChartContent(RectangleMark(x: node.plottable(0, as: Int.self), yStart: node.plottable(1, as: Int.self), yEnd: node.plottable(2, as: Int.self), width: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    case (.int, .double): return AnyChartContent(RectangleMark(x: node.plottable(0, as: Int.self), yStart: node.plottable(1, as: Double.self), yEnd: node.plottable(2, as: Double.self), width: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    case (.double, .string): return AnyChartContent(RectangleMark(x: node.plottable(0, as: Double.self), yStart: node.plottable(1, as: String.self), yEnd: node.plottable(2, as: String.self), width: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    case (.double, .int): return AnyChartContent(RectangleMark(x: node.plottable(0, as: Double.self), yStart: node.plottable(1, as: Int.self), yEnd: node.plottable(2, as: Int.self), width: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    default: return AnyChartContent(RectangleMark(x: node.plottable(0, as: Double.self), yStart: node.plottable(1, as: Double.self), yEnd: node.plottable(2, as: Double.self), width: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    }
}

@MainActor @inline(never)
private func chart293(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch (node.plottableKind(2)) {
    case (.string): return AnyChartContent(RectangleMark(xStart: node.cgFloat(0), xEnd: node.cgFloat(1), y: node.plottable(2, as: String.self), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    case (.int): return AnyChartContent(RectangleMark(xStart: node.cgFloat(0), xEnd: node.cgFloat(1), y: node.plottable(2, as: Int.self), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    default: return AnyChartContent(RectangleMark(xStart: node.cgFloat(0), xEnd: node.cgFloat(1), y: node.plottable(2, as: Double.self), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    }
}

@MainActor @inline(never)
private func chart294(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    AnyChartContent(RectangleMark(xStart: node.cgFloat(0), xEnd: node.cgFloat(1), yStart: node.cgFloat(2), yEnd: node.cgFloat(3)))
}

@MainActor @inline(never)
private func chart295(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch (node.plottableKind(2)) {
    case (.string): return AnyChartContent(RectangleMark(xStart: node.cgFloat(0), xEnd: node.cgFloat(1), yStart: node.plottable(2, as: String.self), yEnd: node.plottable(3, as: String.self)))
    case (.int): return AnyChartContent(RectangleMark(xStart: node.cgFloat(0), xEnd: node.cgFloat(1), yStart: node.plottable(2, as: Int.self), yEnd: node.plottable(3, as: Int.self)))
    default: return AnyChartContent(RectangleMark(xStart: node.cgFloat(0), xEnd: node.cgFloat(1), yStart: node.plottable(2, as: Double.self), yEnd: node.plottable(3, as: Double.self)))
    }
}

@MainActor @inline(never)
private func chart296(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch (node.plottableKind(0), node.plottableKind(2)) {
    case (.string, .string): return AnyChartContent(RectangleMark(xStart: node.plottable(0, as: String.self), xEnd: node.plottable(1, as: String.self), y: node.plottable(2, as: String.self), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    case (.string, .int): return AnyChartContent(RectangleMark(xStart: node.plottable(0, as: String.self), xEnd: node.plottable(1, as: String.self), y: node.plottable(2, as: Int.self), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    case (.string, .double): return AnyChartContent(RectangleMark(xStart: node.plottable(0, as: String.self), xEnd: node.plottable(1, as: String.self), y: node.plottable(2, as: Double.self), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    case (.int, .string): return AnyChartContent(RectangleMark(xStart: node.plottable(0, as: Int.self), xEnd: node.plottable(1, as: Int.self), y: node.plottable(2, as: String.self), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    case (.int, .int): return AnyChartContent(RectangleMark(xStart: node.plottable(0, as: Int.self), xEnd: node.plottable(1, as: Int.self), y: node.plottable(2, as: Int.self), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    case (.int, .double): return AnyChartContent(RectangleMark(xStart: node.plottable(0, as: Int.self), xEnd: node.plottable(1, as: Int.self), y: node.plottable(2, as: Double.self), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    case (.double, .string): return AnyChartContent(RectangleMark(xStart: node.plottable(0, as: Double.self), xEnd: node.plottable(1, as: Double.self), y: node.plottable(2, as: String.self), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    case (.double, .int): return AnyChartContent(RectangleMark(xStart: node.plottable(0, as: Double.self), xEnd: node.plottable(1, as: Double.self), y: node.plottable(2, as: Int.self), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    default: return AnyChartContent(RectangleMark(xStart: node.plottable(0, as: Double.self), xEnd: node.plottable(1, as: Double.self), y: node.plottable(2, as: Double.self), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    }
}

@MainActor @inline(never)
private func chart297(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch (node.plottableKind(0)) {
    case (.string): return AnyChartContent(RectangleMark(xStart: node.plottable(0, as: String.self), xEnd: node.plottable(1, as: String.self), yStart: node.cgFloat(2), yEnd: node.cgFloat(3)))
    case (.int): return AnyChartContent(RectangleMark(xStart: node.plottable(0, as: Int.self), xEnd: node.plottable(1, as: Int.self), yStart: node.cgFloat(2), yEnd: node.cgFloat(3)))
    default: return AnyChartContent(RectangleMark(xStart: node.plottable(0, as: Double.self), xEnd: node.plottable(1, as: Double.self), yStart: node.cgFloat(2), yEnd: node.cgFloat(3)))
    }
}

@MainActor @inline(never)
private func chart298(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch (node.plottableKind(0), node.plottableKind(2)) {
    case (.string, .string): return AnyChartContent(RectangleMark(xStart: node.plottable(0, as: String.self), xEnd: node.plottable(1, as: String.self), yStart: node.plottable(2, as: String.self), yEnd: node.plottable(3, as: String.self)))
    case (.string, .int): return AnyChartContent(RectangleMark(xStart: node.plottable(0, as: String.self), xEnd: node.plottable(1, as: String.self), yStart: node.plottable(2, as: Int.self), yEnd: node.plottable(3, as: Int.self)))
    case (.string, .double): return AnyChartContent(RectangleMark(xStart: node.plottable(0, as: String.self), xEnd: node.plottable(1, as: String.self), yStart: node.plottable(2, as: Double.self), yEnd: node.plottable(3, as: Double.self)))
    case (.int, .string): return AnyChartContent(RectangleMark(xStart: node.plottable(0, as: Int.self), xEnd: node.plottable(1, as: Int.self), yStart: node.plottable(2, as: String.self), yEnd: node.plottable(3, as: String.self)))
    case (.int, .int): return AnyChartContent(RectangleMark(xStart: node.plottable(0, as: Int.self), xEnd: node.plottable(1, as: Int.self), yStart: node.plottable(2, as: Int.self), yEnd: node.plottable(3, as: Int.self)))
    case (.int, .double): return AnyChartContent(RectangleMark(xStart: node.plottable(0, as: Int.self), xEnd: node.plottable(1, as: Int.self), yStart: node.plottable(2, as: Double.self), yEnd: node.plottable(3, as: Double.self)))
    case (.double, .string): return AnyChartContent(RectangleMark(xStart: node.plottable(0, as: Double.self), xEnd: node.plottable(1, as: Double.self), yStart: node.plottable(2, as: String.self), yEnd: node.plottable(3, as: String.self)))
    case (.double, .int): return AnyChartContent(RectangleMark(xStart: node.plottable(0, as: Double.self), xEnd: node.plottable(1, as: Double.self), yStart: node.plottable(2, as: Int.self), yEnd: node.plottable(3, as: Int.self)))
    default: return AnyChartContent(RectangleMark(xStart: node.plottable(0, as: Double.self), xEnd: node.plottable(1, as: Double.self), yStart: node.plottable(2, as: Double.self), yEnd: node.plottable(3, as: Double.self)))
    }
}

@MainActor @inline(never)
private func view299(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(RoundedRectangle(cornerRadius: (node.cgFloat(0) ?? 0), style: (valueArgument_RoundedCornerStyle(node.argumentValue(1), tokens) ?? .continuous)))
}

@MainActor @inline(never)
private func chart301(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch (node.plottableKind(1)) {
    case (.string): return AnyChartContent(RuleMark(x: node.cgFloat(0), yStart: node.plottable(1, as: String.self), yEnd: node.plottable(2, as: String.self)))
    case (.int): return AnyChartContent(RuleMark(x: node.cgFloat(0), yStart: node.plottable(1, as: Int.self), yEnd: node.plottable(2, as: Int.self)))
    default: return AnyChartContent(RuleMark(x: node.cgFloat(0), yStart: node.plottable(1, as: Double.self), yEnd: node.plottable(2, as: Double.self)))
    }
}

@MainActor @inline(never)
private func chart302(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch (node.plottableKind(0)) {
    case (.string): return AnyChartContent(RuleMark(x: node.plottable(0, as: String.self), yStart: node.cgFloat(1), yEnd: node.cgFloat(2)))
    case (.int): return AnyChartContent(RuleMark(x: node.plottable(0, as: Int.self), yStart: node.cgFloat(1), yEnd: node.cgFloat(2)))
    default: return AnyChartContent(RuleMark(x: node.plottable(0, as: Double.self), yStart: node.cgFloat(1), yEnd: node.cgFloat(2)))
    }
}

@MainActor @inline(never)
private func chart303(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch (node.plottableKind(0), node.plottableKind(1)) {
    case (.string, .string): return AnyChartContent(RuleMark(x: node.plottable(0, as: String.self), yStart: node.plottable(1, as: String.self), yEnd: node.plottable(2, as: String.self)))
    case (.string, .int): return AnyChartContent(RuleMark(x: node.plottable(0, as: String.self), yStart: node.plottable(1, as: Int.self), yEnd: node.plottable(2, as: Int.self)))
    case (.string, .double): return AnyChartContent(RuleMark(x: node.plottable(0, as: String.self), yStart: node.plottable(1, as: Double.self), yEnd: node.plottable(2, as: Double.self)))
    case (.int, .string): return AnyChartContent(RuleMark(x: node.plottable(0, as: Int.self), yStart: node.plottable(1, as: String.self), yEnd: node.plottable(2, as: String.self)))
    case (.int, .int): return AnyChartContent(RuleMark(x: node.plottable(0, as: Int.self), yStart: node.plottable(1, as: Int.self), yEnd: node.plottable(2, as: Int.self)))
    case (.int, .double): return AnyChartContent(RuleMark(x: node.plottable(0, as: Int.self), yStart: node.plottable(1, as: Double.self), yEnd: node.plottable(2, as: Double.self)))
    case (.double, .string): return AnyChartContent(RuleMark(x: node.plottable(0, as: Double.self), yStart: node.plottable(1, as: String.self), yEnd: node.plottable(2, as: String.self)))
    case (.double, .int): return AnyChartContent(RuleMark(x: node.plottable(0, as: Double.self), yStart: node.plottable(1, as: Int.self), yEnd: node.plottable(2, as: Int.self)))
    default: return AnyChartContent(RuleMark(x: node.plottable(0, as: Double.self), yStart: node.plottable(1, as: Double.self), yEnd: node.plottable(2, as: Double.self)))
    }
}

@MainActor @inline(never)
private func chart304(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch (node.plottableKind(2)) {
    case (.string): return AnyChartContent(RuleMark(xStart: node.cgFloat(0), xEnd: node.cgFloat(1), y: node.plottable(2, as: String.self)))
    case (.int): return AnyChartContent(RuleMark(xStart: node.cgFloat(0), xEnd: node.cgFloat(1), y: node.plottable(2, as: Int.self)))
    default: return AnyChartContent(RuleMark(xStart: node.cgFloat(0), xEnd: node.cgFloat(1), y: node.plottable(2, as: Double.self)))
    }
}

@MainActor @inline(never)
private func chart305(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch (node.plottableKind(0)) {
    case (.string): return AnyChartContent(RuleMark(xStart: node.plottable(0, as: String.self), xEnd: node.plottable(1, as: String.self), y: node.cgFloat(2)))
    case (.int): return AnyChartContent(RuleMark(xStart: node.plottable(0, as: Int.self), xEnd: node.plottable(1, as: Int.self), y: node.cgFloat(2)))
    default: return AnyChartContent(RuleMark(xStart: node.plottable(0, as: Double.self), xEnd: node.plottable(1, as: Double.self), y: node.cgFloat(2)))
    }
}

@MainActor @inline(never)
private func chart306(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch (node.plottableKind(0), node.plottableKind(2)) {
    case (.string, .string): return AnyChartContent(RuleMark(xStart: node.plottable(0, as: String.self), xEnd: node.plottable(1, as: String.self), y: node.plottable(2, as: String.self)))
    case (.string, .int): return AnyChartContent(RuleMark(xStart: node.plottable(0, as: String.self), xEnd: node.plottable(1, as: String.self), y: node.plottable(2, as: Int.self)))
    case (.string, .double): return AnyChartContent(RuleMark(xStart: node.plottable(0, as: String.self), xEnd: node.plottable(1, as: String.self), y: node.plottable(2, as: Double.self)))
    case (.int, .string): return AnyChartContent(RuleMark(xStart: node.plottable(0, as: Int.self), xEnd: node.plottable(1, as: Int.self), y: node.plottable(2, as: String.self)))
    case (.int, .int): return AnyChartContent(RuleMark(xStart: node.plottable(0, as: Int.self), xEnd: node.plottable(1, as: Int.self), y: node.plottable(2, as: Int.self)))
    case (.int, .double): return AnyChartContent(RuleMark(xStart: node.plottable(0, as: Int.self), xEnd: node.plottable(1, as: Int.self), y: node.plottable(2, as: Double.self)))
    case (.double, .string): return AnyChartContent(RuleMark(xStart: node.plottable(0, as: Double.self), xEnd: node.plottable(1, as: Double.self), y: node.plottable(2, as: String.self)))
    case (.double, .int): return AnyChartContent(RuleMark(xStart: node.plottable(0, as: Double.self), xEnd: node.plottable(1, as: Double.self), y: node.plottable(2, as: Int.self)))
    default: return AnyChartContent(RuleMark(xStart: node.plottable(0, as: Double.self), xEnd: node.plottable(1, as: Double.self), y: node.plottable(2, as: Double.self)))
    }
}

@MainActor @inline(never)
private func view307(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(ScrollView((valueArgument_Axis_Set(node.argumentValue(0), tokens) ?? .vertical), content: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view308(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(ScrollView((valueArgument_Axis_Set(node.argumentValue(0), tokens) ?? .vertical), showsIndicators: (node.bool(1) ?? true), content: { ChildViews(nodes: node.views(2), tokens: tokens) }))
}

@MainActor @inline(never)
private func view309(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Section((node.key(0) ?? LocalizedStringKey("")), content: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view311(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Section((node.resource(0) ?? LocalizedStringResource(stringLiteral: "")), content: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view313(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Section((node.string(0) ?? ""), content: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view315(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Section(content: { ChildViews(nodes: node.views(0), tokens: tokens) }))
}

@MainActor @inline(never)
private func view316(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Section(content: { ChildViews(nodes: node.views(0), tokens: tokens) }, footer: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view317(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Section(content: { ChildViews(nodes: node.views(0), tokens: tokens) }, header: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view318(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Section(content: { ChildViews(nodes: node.views(0), tokens: tokens) }, header: { ChildViews(nodes: node.views(1), tokens: tokens) }, footer: { ChildViews(nodes: node.views(2), tokens: tokens) }))
}

@MainActor @inline(never)
private func view323(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    let shape = node.view(0)
    switch shape.api {
    case 5: return AnyView(shape5(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens))))
    case 40: return AnyView(shape40(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens))))
    case 85: return AnyView(shape85(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens))))
    case 95: return AnyView(shape95(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens))))
    case 117: return AnyView(shape117(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens))))
    case 265: return AnyView(shape265(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens))))
    case 289: return AnyView(shape289(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens))))
    case 299: return AnyView(shape299(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens))))
    case 468: return AnyView(shape468(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens))))
    default: return AnyView(EmptyView())
    }
}

@MainActor @inline(never)
private func view324(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    let shape = node.view(0)
    switch shape.api {
    case 5: return AnyView(shape5(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? AnyShapeStyle(.foreground))))
    case 40: return AnyView(shape40(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? AnyShapeStyle(.foreground))))
    case 85: return AnyView(shape85(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? AnyShapeStyle(.foreground))))
    case 95: return AnyView(shape95(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? AnyShapeStyle(.foreground))))
    case 117: return AnyView(shape117(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? AnyShapeStyle(.foreground))))
    case 265: return AnyView(shape265(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? AnyShapeStyle(.foreground))))
    case 289: return AnyView(shape289(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? AnyShapeStyle(.foreground))))
    case 299: return AnyView(shape299(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? AnyShapeStyle(.foreground))))
    case 468: return AnyView(shape468(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? AnyShapeStyle(.foreground))))
    default: return AnyView(EmptyView())
    }
}

@MainActor @inline(never)
private func view325(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    let shape = node.view(0)
    switch shape.api {
    case 5: return AnyView(shape5(shape, tokens).fill())
    case 40: return AnyView(shape40(shape, tokens).fill())
    case 85: return AnyView(shape85(shape, tokens).fill())
    case 95: return AnyView(shape95(shape, tokens).fill())
    case 117: return AnyView(shape117(shape, tokens).fill())
    case 265: return AnyView(shape265(shape, tokens).fill())
    case 289: return AnyView(shape289(shape, tokens).fill())
    case 299: return AnyView(shape299(shape, tokens).fill())
    case 468: return AnyView(shape468(shape, tokens).fill())
    default: return AnyView(EmptyView())
    }
}

@MainActor @inline(never)
private func view326(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    let shape = node.view(0)
    switch shape.api {
    case 5: return AnyView(shape5(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1)))
    case 40: return AnyView(shape40(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1)))
    case 85: return AnyView(shape85(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1)))
    case 95: return AnyView(shape95(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1)))
    case 117: return AnyView(shape117(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1)))
    case 265: return AnyView(shape265(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1)))
    case 289: return AnyView(shape289(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1)))
    case 299: return AnyView(shape299(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1)))
    case 468: return AnyView(shape468(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1)))
    default: return AnyView(EmptyView())
    }
}

@MainActor @inline(never)
private func view327(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    let shape = node.view(0)
    switch shape.api {
    case 5: return AnyView(shape5(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 40: return AnyView(shape40(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 85: return AnyView(shape85(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 95: return AnyView(shape95(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 117: return AnyView(shape117(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 265: return AnyView(shape265(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 289: return AnyView(shape289(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 299: return AnyView(shape299(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 468: return AnyView(shape468(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    default: return AnyView(EmptyView())
    }
}

@MainActor @inline(never)
private func view330(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Slider(value: (tokens.doubleBinding(node, 0) ?? Binding.constant(0.0)), in: (node.doubleRange(1) ?? 0...1), label: { ChildViews(nodes: node.views(2), tokens: tokens) }, minimumValueLabel: { ChildViews(nodes: node.views(3), tokens: tokens) }, maximumValueLabel: { ChildViews(nodes: node.views(4), tokens: tokens) }))
}

@MainActor @inline(never)
private func view331(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Slider(value: (tokens.doubleBinding(node, 0) ?? Binding.constant(0.0)), in: (node.doubleRange(1) ?? 0...1), label: { ChildViews(nodes: node.views(2), tokens: tokens) }))
}

@MainActor @inline(never)
private func view332(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Slider(value: (tokens.doubleBinding(node, 0) ?? Binding.constant(0.0)), in: (node.doubleRange(1) ?? 0...1)))
}

@MainActor @inline(never)
private func view333(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Slider(value: (tokens.doubleBinding(node, 0) ?? Binding.constant(0.0)), in: (node.doubleRange(1) ?? 0...1), label: { ChildViews(nodes: node.views(3), tokens: tokens) }))
}

@MainActor @inline(never)
private func view335(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Spacer(minLength: node.cgFloat(0)))
}

@MainActor @inline(never)
private func view337(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Stepper((node.key(0) ?? LocalizedStringKey("")), value: (tokens.doubleBinding(node, 1) ?? Binding.constant(0.0)), in: (node.doubleRange(2) ?? 0.0...1.0), step: (node.double(3) ?? 1)))
}

@MainActor @inline(never)
private func view338(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Stepper((node.key(0) ?? LocalizedStringKey("")), value: (tokens.doubleBinding(node, 1) ?? Binding.constant(0.0)), step: (node.double(2) ?? 1)))
}

@MainActor @inline(never)
private func view339(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Stepper((node.key(0) ?? LocalizedStringKey("")), value: (tokens.intBinding(node, 1) ?? Binding.constant(0)), in: (node.intRange(2) ?? 0...1), step: (node.int(3) ?? 1)))
}

@MainActor @inline(never)
private func view340(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Stepper((node.key(0) ?? LocalizedStringKey("")), value: (tokens.intBinding(node, 1) ?? Binding.constant(0)), step: (node.int(2) ?? 1)))
}

@MainActor @inline(never)
private func view344(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Stepper((node.resource(0) ?? LocalizedStringResource(stringLiteral: "")), value: (tokens.doubleBinding(node, 1) ?? Binding.constant(0.0)), in: (node.doubleRange(2) ?? 0.0...1.0), step: (node.double(3) ?? 1)))
}

@MainActor @inline(never)
private func view345(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Stepper((node.resource(0) ?? LocalizedStringResource(stringLiteral: "")), value: (tokens.doubleBinding(node, 1) ?? Binding.constant(0.0)), step: (node.double(2) ?? 1)))
}

@MainActor @inline(never)
private func view346(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Stepper((node.resource(0) ?? LocalizedStringResource(stringLiteral: "")), value: (tokens.intBinding(node, 1) ?? Binding.constant(0)), in: (node.intRange(2) ?? 0...1), step: (node.int(3) ?? 1)))
}

@MainActor @inline(never)
private func view347(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Stepper((node.resource(0) ?? LocalizedStringResource(stringLiteral: "")), value: (tokens.intBinding(node, 1) ?? Binding.constant(0)), step: (node.int(2) ?? 1)))
}

@MainActor @inline(never)
private func view351(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Stepper((node.string(0) ?? ""), value: (tokens.doubleBinding(node, 1) ?? Binding.constant(0.0)), in: (node.doubleRange(2) ?? 0.0...1.0), step: (node.double(3) ?? 1)))
}

@MainActor @inline(never)
private func view352(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Stepper((node.string(0) ?? ""), value: (tokens.doubleBinding(node, 1) ?? Binding.constant(0.0)), step: (node.double(2) ?? 1)))
}

@MainActor @inline(never)
private func view353(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Stepper((node.string(0) ?? ""), value: (tokens.intBinding(node, 1) ?? Binding.constant(0)), in: (node.intRange(2) ?? 0...1), step: (node.int(3) ?? 1)))
}

@MainActor @inline(never)
private func view354(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Stepper((node.string(0) ?? ""), value: (tokens.intBinding(node, 1) ?? Binding.constant(0)), step: (node.int(2) ?? 1)))
}

@MainActor @inline(never)
private func view359(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Stepper(value: (tokens.doubleBinding(node, 0) ?? Binding.constant(0.0)), in: (node.doubleRange(1) ?? 0.0...1.0), step: (node.double(2) ?? 1), label: { ChildViews(nodes: node.views(3), tokens: tokens) }))
}

@MainActor @inline(never)
private func view360(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Stepper(value: (tokens.doubleBinding(node, 0) ?? Binding.constant(0.0)), in: (node.doubleRange(1) ?? 0.0...1.0), step: (node.double(2) ?? 1), label: { ChildViews(nodes: node.views(4), tokens: tokens) }))
}

@MainActor @inline(never)
private func view361(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Stepper(value: (tokens.doubleBinding(node, 0) ?? Binding.constant(0.0)), step: (node.double(1) ?? 1), label: { ChildViews(nodes: node.views(2), tokens: tokens) }))
}

@MainActor @inline(never)
private func view362(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Stepper(value: (tokens.doubleBinding(node, 0) ?? Binding.constant(0.0)), step: (node.double(1) ?? 1), label: { ChildViews(nodes: node.views(3), tokens: tokens) }))
}

@MainActor @inline(never)
private func view363(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Stepper(value: (tokens.intBinding(node, 0) ?? Binding.constant(0)), in: (node.intRange(1) ?? 0...1), step: (node.int(2) ?? 1), label: { ChildViews(nodes: node.views(3), tokens: tokens) }))
}

@MainActor @inline(never)
private func view364(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Stepper(value: (tokens.intBinding(node, 0) ?? Binding.constant(0)), in: (node.intRange(1) ?? 0...1), step: (node.int(2) ?? 1), label: { ChildViews(nodes: node.views(4), tokens: tokens) }))
}

@MainActor @inline(never)
private func view365(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Stepper(value: (tokens.intBinding(node, 0) ?? Binding.constant(0)), step: (node.int(1) ?? 1), label: { ChildViews(nodes: node.views(2), tokens: tokens) }))
}

@MainActor @inline(never)
private func view366(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Stepper(value: (tokens.intBinding(node, 0) ?? Binding.constant(0)), step: (node.int(1) ?? 1), label: { ChildViews(nodes: node.views(3), tokens: tokens) }))
}

@MainActor @inline(never)
private func text369(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).accessibilityHeading((valueArgument_AccessibilityHeadingLevel(node.argumentValue(1), tokens) ?? value_AccessibilityHeadingLevel(0, tokens)))
}

@MainActor @inline(never)
private func text370(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).accessibilityLabel((node.key(1) ?? LocalizedStringKey("")))
}

@MainActor @inline(never)
private func text371(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).accessibilityLabel((node.resource(1) ?? LocalizedStringResource(stringLiteral: "")))
}

@MainActor @inline(never)
private func text372(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).accessibilityLabel((node.string(1) ?? ""))
}

@MainActor @inline(never)
private func text374(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).accessibilityTextContentType((valueArgument_AccessibilityTextContentType(node.argumentValue(1), tokens) ?? value_AccessibilityTextContentType(0, tokens)))
}

@MainActor @inline(never)
private func text375(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).baselineOffset((node.cgFloat(1) ?? 0))
}

@MainActor @inline(never)
private func text376(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).bold()
}

@MainActor @inline(never)
private func text377(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).bold((node.bool(1) ?? false))
}

@MainActor @inline(never)
private func text378(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).font(valueArgument_Font(node.argumentValue(1), tokens))
}

@MainActor @inline(never)
private func text379(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).fontDesign(valueArgument_Font_Design(node.argumentValue(1), tokens))
}

@MainActor @inline(never)
private func text380(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).fontWeight(valueArgument_Font_Weight(node.argumentValue(1), tokens))
}

@MainActor @inline(never)
private func text381(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).fontWidth(valueArgument_Font_Width(node.argumentValue(1), tokens))
}

@MainActor @inline(never)
private func text382(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).foregroundColor(valueArgument_Color(node.argumentValue(1), tokens))
}

@MainActor @inline(never)
private func text383(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).foregroundStyle((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)))
}

@MainActor @inline(never)
private func text384(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    Text((node.key(0) ?? LocalizedStringKey("")), tableName: node.string(1))
}

@MainActor @inline(never)
private func text385(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    Text((node.resource(0) ?? LocalizedStringResource(stringLiteral: "")))
}

@MainActor @inline(never)
private func text386(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    Text((node.string(0) ?? ""))
}

@MainActor @inline(never)
private func text392(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    Text(verbatim: (node.string(0) ?? ""))
}

@MainActor @inline(never)
private func text393(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).italic()
}

@MainActor @inline(never)
private func text394(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).italic((node.bool(1) ?? false))
}

@MainActor @inline(never)
private func text395(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).kerning((node.cgFloat(1) ?? 0))
}

@MainActor @inline(never)
private func text396(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).monospaced((node.bool(1) ?? true))
}

@MainActor @inline(never)
private func text397(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).monospacedDigit()
}

@MainActor @inline(never)
private func text398(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).speechAdjustedPitch((node.double(1) ?? 0))
}

@MainActor @inline(never)
private func text399(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).speechAlwaysIncludesPunctuation((node.bool(1) ?? true))
}

@MainActor @inline(never)
private func text400(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).speechAnnouncementsQueued((node.bool(1) ?? true))
}

@MainActor @inline(never)
private func text401(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).speechSpellsOutCharacters((node.bool(1) ?? true))
}

@MainActor @inline(never)
private func text402(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).strikethrough((node.bool(1) ?? true), color: valueArgument_Color(node.argumentValue(2), tokens))
}

@MainActor @inline(never)
private func text403(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).strikethrough((node.bool(1) ?? true), pattern: (valueArgument_Text_LineStyle_Pattern(node.argumentValue(2), tokens) ?? value_Text_LineStyle_Pattern(0, tokens)), color: valueArgument_Color(node.argumentValue(3), tokens))
}

@MainActor @inline(never)
private func text404(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).textScale((valueArgument_Text_Scale(node.argumentValue(1), tokens) ?? value_Text_Scale(0, tokens)), isEnabled: (node.bool(2) ?? true))
}

@MainActor @inline(never)
private func text405(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).tracking((node.cgFloat(1) ?? 0))
}

@MainActor @inline(never)
private func text407(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).typesettingLanguage((valueArgument_TypesettingLanguage(node.argumentValue(1), tokens) ?? value_TypesettingLanguage(0, tokens)), isEnabled: (node.bool(2) ?? true))
}

@MainActor @inline(never)
private func text408(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).underline((node.bool(1) ?? true), color: valueArgument_Color(node.argumentValue(2), tokens))
}

@MainActor @inline(never)
private func text409(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).underline((node.bool(1) ?? true), pattern: (valueArgument_Text_LineStyle_Pattern(node.argumentValue(2), tokens) ?? value_Text_LineStyle_Pattern(0, tokens)), color: valueArgument_Color(node.argumentValue(3), tokens))
}

@MainActor @inline(never)
private func view410(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(TextField((node.key(0) ?? LocalizedStringKey("")), text: (tokens.stringBinding(node, 1) ?? Binding.constant(""))))
}

@MainActor @inline(never)
private func view411(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(TextField((node.key(0) ?? LocalizedStringKey("")), text: (tokens.stringBinding(node, 1) ?? Binding.constant("")), axis: (valueArgument_Axis(node.argumentValue(2), tokens) ?? value_Axis(0, tokens))))
}

@MainActor @inline(never)
private func view423(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(TextField((node.resource(0) ?? LocalizedStringResource(stringLiteral: "")), text: (tokens.stringBinding(node, 1) ?? Binding.constant("")), axis: (valueArgument_Axis(node.argumentValue(2), tokens) ?? value_Axis(0, tokens))))
}

@MainActor @inline(never)
private func view429(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(TextField((node.string(0) ?? ""), text: (tokens.stringBinding(node, 1) ?? Binding.constant(""))))
}

@MainActor @inline(never)
private func view430(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(TextField((node.string(0) ?? ""), text: (tokens.stringBinding(node, 1) ?? Binding.constant("")), axis: (valueArgument_Axis(node.argumentValue(2), tokens) ?? value_Axis(0, tokens))))
}

@MainActor @inline(never)
private func view442(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(TextField(text: (tokens.stringBinding(node, 0) ?? Binding.constant("")), axis: (valueArgument_Axis(node.argumentValue(2), tokens) ?? value_Axis(0, tokens)), label: { ChildViews(nodes: node.views(3), tokens: tokens) }))
}

@MainActor @inline(never)
private func view443(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(TextField(text: (tokens.stringBinding(node, 0) ?? Binding.constant("")), label: { ChildViews(nodes: node.views(2), tokens: tokens) }))
}

@MainActor @inline(never)
private func view448(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Toggle((node.key(0) ?? LocalizedStringKey("")), isOn: (tokens.boolBinding(node, 1) ?? Binding.constant(false))))
}

@MainActor @inline(never)
private func view454(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Toggle((node.resource(0) ?? LocalizedStringResource(stringLiteral: "")), isOn: (tokens.boolBinding(node, 1) ?? Binding.constant(false))))
}

@MainActor @inline(never)
private func view460(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Toggle((node.string(0) ?? ""), isOn: (tokens.boolBinding(node, 1) ?? Binding.constant(false))))
}

@MainActor @inline(never)
private func view465(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Toggle(isOn: (tokens.boolBinding(node, 0) ?? Binding.constant(false)), label: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view468(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(UnevenRoundedRectangle(topLeadingRadius: (node.cgFloat(0) ?? 0), bottomLeadingRadius: (node.cgFloat(1) ?? 0), bottomTrailingRadius: (node.cgFloat(2) ?? 0), topTrailingRadius: (node.cgFloat(3) ?? 0), style: (valueArgument_RoundedCornerStyle(node.argumentValue(4), tokens) ?? .continuous)))
}

@MainActor @inline(never)
private func view469(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(VStack(alignment: (valueArgument_HorizontalAlignment(node.argumentValue(0), tokens) ?? .center), spacing: node.cgFloat(1), content: { ChildViews(nodes: node.views(2), tokens: tokens) }))
}

@MainActor @inline(never)
private func view470(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).accentColor(valueArgument_Color(node.argumentValue(1), tokens)))
}

@MainActor @inline(never)
private func view471(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).accessibilityActions({ ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view472(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).accessibilityChildren(children: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view473(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).accessibilityElement(children: (valueArgument_AccessibilityChildBehavior(node.argumentValue(1), tokens) ?? .ignore)))
}

@MainActor @inline(never)
private func view474(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).accessibilityIgnoresInvertColors((node.bool(1) ?? true)))
}

@MainActor @inline(never)
private func view475(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).accessibilityRepresentation(representation: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view476(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).accessibilityShowsLargeContentViewer())
}

@MainActor @inline(never)
private func view477(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).accessibilityShowsLargeContentViewer({ ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view478(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).allowedDynamicRange(valueArgument_Image_DynamicRange(node.argumentValue(1), tokens)))
}

@MainActor @inline(never)
private func view479(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).allowsHitTesting((node.bool(1) ?? false)))
}

@MainActor @inline(never)
private func view480(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).allowsTightening((node.bool(1) ?? false)))
}

@MainActor @inline(never)
private func view481(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).alternatingRowBackgrounds((valueArgument_AlternatingRowBackgroundBehavior(node.argumentValue(1), tokens) ?? .enabled)))
}

@MainActor @inline(never)
private func view482(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).animation(valueArgument_Animation(node.argumentValue(1), tokens)))
}

@MainActor @inline(never)
private func view485(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).aspectRatio(node.cgFloat(1), contentMode: (valueArgument_ContentMode(node.argumentValue(2), tokens) ?? value_ContentMode(0, tokens))))
}

@MainActor @inline(never)
private func view487(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).autocorrectionDisabled((node.bool(1) ?? true)))
}

@MainActor @inline(never)
private func view489(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).background((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), ignoresSafeAreaEdges: (valueArgument_Edge_Set(node.argumentValue(2), tokens) ?? .all)))
}

@MainActor @inline(never)
private func view490(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).background((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), in: shapeArgument(node.view(2), tokens)))
}

@MainActor @inline(never)
private func view492(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).background(alignment: (valueArgument_Alignment(node.argumentValue(1), tokens) ?? .center), content: { ChildViews(nodes: node.views(2), tokens: tokens) }))
}

@MainActor @inline(never)
private func view493(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).background(ignoresSafeAreaEdges: (valueArgument_Edge_Set(node.argumentValue(1), tokens) ?? .all)))
}

@MainActor @inline(never)
private func view494(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).background(in: shapeArgument(node.view(1), tokens)))
}

@MainActor @inline(never)
private func view496(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).backgroundStyle((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens))))
}

@MainActor @inline(never)
private func view497(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).badge((node.int(1) ?? 0)))
}

@MainActor @inline(never)
private func view498(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).badge(node.key(1)))
}

@MainActor @inline(never)
private func view499(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).badge(node.resource(1)))
}

@MainActor @inline(never)
private func view500(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).badge(node.string(1)))
}

@MainActor @inline(never)
private func view502(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).badgeProminence((valueArgument_BadgeProminence(node.argumentValue(1), tokens) ?? value_BadgeProminence(0, tokens))))
}

@MainActor @inline(never)
private func view503(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).baselineOffset((node.cgFloat(1) ?? 0)))
}

@MainActor @inline(never)
private func view504(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).blendMode((valueArgument_BlendMode(node.argumentValue(1), tokens) ?? value_BlendMode(0, tokens))))
}

@MainActor @inline(never)
private func view505(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).blur(radius: (node.cgFloat(1) ?? 0), opaque: (node.bool(2) ?? false)))
}

@MainActor @inline(never)
private func view506(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).bold((node.bool(1) ?? true)))
}

@MainActor @inline(never)
private func view507(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).border((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), width: (node.cgFloat(2) ?? 1)))
}

@MainActor @inline(never)
private func view508(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).brightness((node.double(1) ?? 0)))
}

@MainActor @inline(never)
private func view509(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).buttonBorderShape((valueArgument_ButtonBorderShape(node.argumentValue(1), tokens) ?? value_ButtonBorderShape(0, tokens))))
}

@MainActor @inline(never)
private func view510(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).buttonRepeatBehavior((valueArgument_ButtonRepeatBehavior(node.argumentValue(1), tokens) ?? value_ButtonRepeatBehavior(0, tokens))))
}

@MainActor @inline(never)
private func view511(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    switch node.int(1) ?? 0 {
    case 1: return AnyView(renderView(node.view(0), tokens).buttonStyle(.accessoryBarAction))
    case 2: return AnyView(renderView(node.view(0), tokens).buttonStyle(.automatic))
    case 3: return AnyView(renderView(node.view(0), tokens).buttonStyle(.bordered))
    case 4: return AnyView(renderView(node.view(0), tokens).buttonStyle(.borderedProminent))
    case 5: return AnyView(renderView(node.view(0), tokens).buttonStyle(.borderless))
    case 6: return AnyView(renderView(node.view(0), tokens).buttonStyle(.link))
    case 7: return AnyView(renderView(node.view(0), tokens).buttonStyle(.plain))
    default: return AnyView(renderView(node.view(0), tokens).buttonStyle(.accessoryBar))
    }
}

@MainActor @inline(never)
private func view512(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).chartLegend((valueArgument_Visibility(node.argumentValue(1), tokens) ?? value_Visibility(0, tokens))))
}

@MainActor @inline(never)
private func view513(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).chartLegend(position: (valueArgument_AnnotationPosition(node.argumentValue(1), tokens) ?? .automatic), alignment: valueArgument_Alignment(node.argumentValue(2), tokens), spacing: node.cgFloat(3)))
}

@MainActor @inline(never)
private func view514(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).chartLegend(position: (valueArgument_AnnotationPosition(node.argumentValue(1), tokens) ?? .automatic), alignment: valueArgument_Alignment(node.argumentValue(2), tokens), spacing: node.cgFloat(3), content: { ChildViews(nodes: node.views(4), tokens: tokens) }))
}

@MainActor @inline(never)
private func view515(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).chartScrollableAxes((valueArgument_Axis_Set(node.argumentValue(1), tokens) ?? value_Axis_Set(0, tokens))))
}

@MainActor @inline(never)
private func view516(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).chartXAxis((valueArgument_Visibility(node.argumentValue(1), tokens) ?? value_Visibility(0, tokens))))
}

@MainActor @inline(never)
private func view518(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).chartXAxisLabel((node.key(1) ?? LocalizedStringKey("")), position: (valueArgument_AnnotationPosition(node.argumentValue(2), tokens) ?? .automatic), alignment: valueArgument_Alignment(node.argumentValue(3), tokens), spacing: node.cgFloat(4)))
}

@MainActor @inline(never)
private func view519(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).chartXAxisLabel((node.resource(1) ?? LocalizedStringResource(stringLiteral: "")), position: (valueArgument_AnnotationPosition(node.argumentValue(2), tokens) ?? .automatic), alignment: valueArgument_Alignment(node.argumentValue(3), tokens), spacing: node.cgFloat(4)))
}

@MainActor @inline(never)
private func view520(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).chartXAxisLabel((node.string(1) ?? ""), position: (valueArgument_AnnotationPosition(node.argumentValue(2), tokens) ?? .automatic), alignment: valueArgument_Alignment(node.argumentValue(3), tokens), spacing: node.cgFloat(4)))
}

@MainActor @inline(never)
private func view521(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).chartXAxisLabel(position: (valueArgument_AnnotationPosition(node.argumentValue(1), tokens) ?? .automatic), alignment: valueArgument_Alignment(node.argumentValue(2), tokens), spacing: node.cgFloat(3), content: { ChildViews(nodes: node.views(4), tokens: tokens) }))
}

@MainActor @inline(never)
private func view522(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).chartYAxis((valueArgument_Visibility(node.argumentValue(1), tokens) ?? value_Visibility(0, tokens))))
}

@MainActor @inline(never)
private func view524(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).chartYAxisLabel((node.key(1) ?? LocalizedStringKey("")), position: (valueArgument_AnnotationPosition(node.argumentValue(2), tokens) ?? .automatic), alignment: valueArgument_Alignment(node.argumentValue(3), tokens), spacing: node.cgFloat(4)))
}

@MainActor @inline(never)
private func view525(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).chartYAxisLabel((node.resource(1) ?? LocalizedStringResource(stringLiteral: "")), position: (valueArgument_AnnotationPosition(node.argumentValue(2), tokens) ?? .automatic), alignment: valueArgument_Alignment(node.argumentValue(3), tokens), spacing: node.cgFloat(4)))
}

@MainActor @inline(never)
private func view526(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).chartYAxisLabel((node.string(1) ?? ""), position: (valueArgument_AnnotationPosition(node.argumentValue(2), tokens) ?? .automatic), alignment: valueArgument_Alignment(node.argumentValue(3), tokens), spacing: node.cgFloat(4)))
}

@MainActor @inline(never)
private func view527(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).chartYAxisLabel(position: (valueArgument_AnnotationPosition(node.argumentValue(1), tokens) ?? .automatic), alignment: valueArgument_Alignment(node.argumentValue(2), tokens), spacing: node.cgFloat(3), content: { ChildViews(nodes: node.views(4), tokens: tokens) }))
}

@MainActor @inline(never)
private func view528(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).clipShape(shapeArgument(node.view(1), tokens)))
}

@MainActor @inline(never)
private func view529(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).clipped(antialiased: (node.bool(1) ?? false)))
}

@MainActor @inline(never)
private func view530(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).colorInvert())
}

@MainActor @inline(never)
private func view531(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).colorMultiply((valueArgument_Color(node.argumentValue(1), tokens) ?? value_Color(0, tokens))))
}

@MainActor @inline(never)
private func view532(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).colorScheme((valueArgument_ColorScheme(node.argumentValue(1), tokens) ?? value_ColorScheme(0, tokens))))
}

@MainActor @inline(never)
private func view533(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).compositingGroup())
}

@MainActor @inline(never)
private func view534(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).contentMargins((node.cgFloat(1) ?? 0), for: (valueArgument_ContentMarginPlacement(node.argumentValue(2), tokens) ?? .automatic)))
}

@MainActor @inline(never)
private func view535(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).contentMargins((valueArgument_Edge_Set(node.argumentValue(1), tokens) ?? .all), node.cgFloat(2), for: (valueArgument_ContentMarginPlacement(node.argumentValue(3), tokens) ?? .automatic)))
}

@MainActor @inline(never)
private func view537(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).contentShape(shapeArgument(node.view(1), tokens), eoFill: (node.bool(2) ?? false)))
}

@MainActor @inline(never)
private func view538(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).contentShape((valueArgument_ContentShapeKinds(node.argumentValue(1), tokens) ?? value_ContentShapeKinds(0, tokens)), shapeArgument(node.view(2), tokens), eoFill: (node.bool(3) ?? false)))
}

@MainActor @inline(never)
private func view539(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).contentTransition((valueArgument_ContentTransition(node.argumentValue(1), tokens) ?? value_ContentTransition(0, tokens))))
}

@MainActor @inline(never)
private func view542(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).contextMenu(menuItems: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view543(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).contextMenu(menuItems: { ChildViews(nodes: node.views(1), tokens: tokens) }, preview: { ChildViews(nodes: node.views(2), tokens: tokens) }))
}

@MainActor @inline(never)
private func view544(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).contrast((node.double(1) ?? 0)))
}

@MainActor @inline(never)
private func view545(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    switch node.int(1) ?? 0 {
    case 1: return AnyView(renderView(node.view(0), tokens).controlGroupStyle(.compactMenu))
    case 2: return AnyView(renderView(node.view(0), tokens).controlGroupStyle(.menu))
    case 3: return AnyView(renderView(node.view(0), tokens).controlGroupStyle(.navigation))
    case 4: return AnyView(renderView(node.view(0), tokens).controlGroupStyle(.palette))
    default: return AnyView(renderView(node.view(0), tokens).controlGroupStyle(.automatic))
    }
}

@MainActor @inline(never)
private func view546(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).controlSize((valueArgument_ControlSize(node.argumentValue(1), tokens) ?? value_ControlSize(0, tokens))))
}

@MainActor @inline(never)
private func view547(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).cornerRadius((node.cgFloat(1) ?? 0), antialiased: (node.bool(2) ?? true)))
}

@MainActor @inline(never)
private func view548(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    switch node.int(1) ?? 0 {
    case 1: return AnyView(renderView(node.view(0), tokens).datePickerStyle(.compact))
    case 2: return AnyView(renderView(node.view(0), tokens).datePickerStyle(.field))
    case 3: return AnyView(renderView(node.view(0), tokens).datePickerStyle(.graphical))
    case 4: return AnyView(renderView(node.view(0), tokens).datePickerStyle(.stepperField))
    default: return AnyView(renderView(node.view(0), tokens).datePickerStyle(.automatic))
    }
}

@MainActor @inline(never)
private func view549(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).defaultScrollAnchor(valueArgument_UnitPoint(node.argumentValue(1), tokens)))
}

@MainActor @inline(never)
private func view550(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).deleteDisabled((node.bool(1) ?? false)))
}

@MainActor @inline(never)
private func view551(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).dialogSeverity((valueArgument_DialogSeverity(node.argumentValue(1), tokens) ?? value_DialogSeverity(0, tokens))))
}

@MainActor @inline(never)
private func view552(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).disableAutocorrection(node.bool(1)))
}

@MainActor @inline(never)
private func view553(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).disabled((node.bool(1) ?? false)))
}

@MainActor @inline(never)
private func view554(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    switch node.int(1) ?? 0 {
    default: return AnyView(renderView(node.view(0), tokens).disclosureGroupStyle(.automatic))
    }
}

@MainActor @inline(never)
private func view555(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).drawingGroup(opaque: (node.bool(1) ?? false), colorMode: (valueArgument_ColorRenderingMode(node.argumentValue(2), tokens) ?? .nonLinear)))
}

@MainActor @inline(never)
private func view557(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).dynamicTypeSize((valueArgument_DynamicTypeSize(node.argumentValue(1), tokens) ?? value_DynamicTypeSize(0, tokens))))
}

@MainActor @inline(never)
private func view558(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).edgesIgnoringSafeArea((valueArgument_Edge_Set(node.argumentValue(1), tokens) ?? value_Edge_Set(0, tokens))))
}

@MainActor @inline(never)
private func view559(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).fileDialogBrowserOptions((valueArgument_FileDialogBrowserOptions(node.argumentValue(1), tokens) ?? value_FileDialogBrowserOptions(0, tokens))))
}

@MainActor @inline(never)
private func view560(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).fileDialogConfirmationLabel((node.key(1) ?? LocalizedStringKey(""))))
}

@MainActor @inline(never)
private func view561(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).fileDialogConfirmationLabel((node.resource(1) ?? LocalizedStringResource(stringLiteral: ""))))
}

@MainActor @inline(never)
private func view562(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).fileDialogConfirmationLabel((node.string(1) ?? "")))
}

@MainActor @inline(never)
private func view564(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).fileDialogCustomizationID((node.string(1) ?? "")))
}

@MainActor @inline(never)
private func view565(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).fileDialogImportsUnresolvedAliases((node.bool(1) ?? false)))
}

@MainActor @inline(never)
private func view566(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).fileDialogMessage((node.key(1) ?? LocalizedStringKey(""))))
}

@MainActor @inline(never)
private func view567(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).fileDialogMessage((node.resource(1) ?? LocalizedStringResource(stringLiteral: ""))))
}

@MainActor @inline(never)
private func view568(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).fileDialogMessage((node.string(1) ?? "")))
}

@MainActor @inline(never)
private func view570(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).fileExporterFilenameLabel((node.key(1) ?? LocalizedStringKey(""))))
}

@MainActor @inline(never)
private func view571(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).fileExporterFilenameLabel((node.resource(1) ?? LocalizedStringResource(stringLiteral: ""))))
}

@MainActor @inline(never)
private func view572(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).fileExporterFilenameLabel((node.string(1) ?? "")))
}

@MainActor @inline(never)
private func view574(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).fixedSize())
}

@MainActor @inline(never)
private func view575(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).fixedSize(horizontal: (node.bool(1) ?? false), vertical: (node.bool(2) ?? false)))
}

@MainActor @inline(never)
private func view576(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).flipsForRightToLeftLayoutDirection((node.bool(1) ?? false)))
}

@MainActor @inline(never)
private func view577(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).focusEffectDisabled((node.bool(1) ?? true)))
}

@MainActor @inline(never)
private func view578(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).focusSection())
}

@MainActor @inline(never)
private func view579(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).focusable((node.bool(1) ?? true)))
}

@MainActor @inline(never)
private func view580(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).focusable((node.bool(1) ?? true), interactions: (valueArgument_FocusInteractions(node.argumentValue(2), tokens) ?? value_FocusInteractions(0, tokens))))
}

@MainActor @inline(never)
private func view581(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).font(valueArgument_Font(node.argumentValue(1), tokens)))
}

@MainActor @inline(never)
private func view582(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).fontDesign(valueArgument_Font_Design(node.argumentValue(1), tokens)))
}

@MainActor @inline(never)
private func view583(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).fontWeight(valueArgument_Font_Weight(node.argumentValue(1), tokens)))
}

@MainActor @inline(never)
private func view584(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).fontWidth(valueArgument_Font_Width(node.argumentValue(1), tokens)))
}

@MainActor @inline(never)
private func view585(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).foregroundColor(valueArgument_Color(node.argumentValue(1), tokens)))
}

@MainActor @inline(never)
private func view586(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).foregroundStyle((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens))))
}

@MainActor @inline(never)
private func view587(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).foregroundStyle((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), (valueArgument_AnyShapeStyleValue(node.argumentValue(2), tokens) ?? value_AnyShapeStyleValue(0, tokens))))
}

@MainActor @inline(never)
private func view588(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).foregroundStyle((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), (valueArgument_AnyShapeStyleValue(node.argumentValue(2), tokens) ?? value_AnyShapeStyleValue(0, tokens)), (valueArgument_AnyShapeStyleValue(node.argumentValue(3), tokens) ?? value_AnyShapeStyleValue(0, tokens))))
}

@MainActor @inline(never)
private func view589(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    switch node.int(1) ?? 0 {
    case 1: return AnyView(renderView(node.view(0), tokens).formStyle(.columns))
    default: return AnyView(renderView(node.view(0), tokens).formStyle(.automatic))
    }
}

@MainActor @inline(never)
private func view590(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).frame(minWidth: node.cgFloat(1), idealWidth: node.cgFloat(2), maxWidth: node.cgFloat(3), minHeight: node.cgFloat(4), idealHeight: node.cgFloat(5), maxHeight: node.cgFloat(6), alignment: (valueArgument_Alignment(node.argumentValue(7), tokens) ?? .center)))
}

@MainActor @inline(never)
private func view591(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).frame(width: node.cgFloat(1), height: node.cgFloat(2), alignment: (valueArgument_Alignment(node.argumentValue(3), tokens) ?? .center)))
}

@MainActor @inline(never)
private func view592(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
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
private func view593(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).geometryGroup())
}

@MainActor @inline(never)
private func view594(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).grayscale((node.double(1) ?? 0)))
}

@MainActor @inline(never)
private func view595(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).gridCellAnchor((valueArgument_UnitPoint(node.argumentValue(1), tokens) ?? value_UnitPoint(0, tokens))))
}

@MainActor @inline(never)
private func view596(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).gridCellUnsizedAxes((valueArgument_Axis_Set(node.argumentValue(1), tokens) ?? value_Axis_Set(0, tokens))))
}

@MainActor @inline(never)
private func view597(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).gridColumnAlignment((valueArgument_HorizontalAlignment(node.argumentValue(1), tokens) ?? value_HorizontalAlignment(0, tokens))))
}

@MainActor @inline(never)
private func view598(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    switch node.int(1) ?? 0 {
    default: return AnyView(renderView(node.view(0), tokens).groupBoxStyle(.automatic))
    }
}

@MainActor @inline(never)
private func view599(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).headerProminence((valueArgument_Prominence(node.argumentValue(1), tokens) ?? value_Prominence(0, tokens))))
}

@MainActor @inline(never)
private func view600(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).help((node.key(1) ?? LocalizedStringKey(""))))
}

@MainActor @inline(never)
private func view601(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).help((node.resource(1) ?? LocalizedStringResource(stringLiteral: ""))))
}

@MainActor @inline(never)
private func view602(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).help((node.string(1) ?? "")))
}

@MainActor @inline(never)
private func view604(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).hidden())
}

@MainActor @inline(never)
private func view605(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).horizontalRadioGroupLayout())
}

@MainActor @inline(never)
private func view606(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).hueRotation((valueArgument_Angle(node.argumentValue(1), tokens) ?? value_Angle(0, tokens))))
}

@MainActor @inline(never)
private func view607(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).ignoresSafeArea((valueArgument_SafeAreaRegions(node.argumentValue(1), tokens) ?? .all), edges: (valueArgument_Edge_Set(node.argumentValue(2), tokens) ?? .all)))
}

@MainActor @inline(never)
private func view608(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).imageScale((valueArgument_Image_Scale(node.argumentValue(1), tokens) ?? value_Image_Scale(0, tokens))))
}

@MainActor @inline(never)
private func view609(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).inspectorColumnWidth((node.cgFloat(1) ?? 0)))
}

@MainActor @inline(never)
private func view610(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).inspectorColumnWidth(min: node.cgFloat(1), ideal: (node.cgFloat(2) ?? 0), max: node.cgFloat(3)))
}

@MainActor @inline(never)
private func view611(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).interactionActivityTrackingTag((node.string(1) ?? "")))
}

@MainActor @inline(never)
private func view612(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).invalidatableContent((node.bool(1) ?? true)))
}

@MainActor @inline(never)
private func view613(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).italic((node.bool(1) ?? true)))
}

@MainActor @inline(never)
private func view614(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).kerning((node.cgFloat(1) ?? 0)))
}

@MainActor @inline(never)
private func view615(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    switch node.int(1) ?? 0 {
    case 1: return AnyView(renderView(node.view(0), tokens).labelStyle(.iconOnly))
    case 2: return AnyView(renderView(node.view(0), tokens).labelStyle(.titleAndIcon))
    case 3: return AnyView(renderView(node.view(0), tokens).labelStyle(.titleOnly))
    default: return AnyView(renderView(node.view(0), tokens).labelStyle(.automatic))
    }
}

@MainActor @inline(never)
private func view616(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    switch node.int(1) ?? 0 {
    default: return AnyView(renderView(node.view(0), tokens).labeledContentStyle(.automatic))
    }
}

@MainActor @inline(never)
private func view617(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).labelsHidden())
}

@MainActor @inline(never)
private func view618(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).layoutDirectionBehavior((valueArgument_LayoutDirectionBehavior(node.argumentValue(1), tokens) ?? value_LayoutDirectionBehavior(0, tokens))))
}

@MainActor @inline(never)
private func view619(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).layoutPriority((node.double(1) ?? 0)))
}

@MainActor @inline(never)
private func view620(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).lineLimit(node.int(1)))
}

@MainActor @inline(never)
private func view622(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).lineSpacing((node.cgFloat(1) ?? 0)))
}

@MainActor @inline(never)
private func view623(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).listItemTint(valueArgument_Color(node.argumentValue(1), tokens)))
}

@MainActor @inline(never)
private func view624(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).listItemTint(valueArgument_ListItemTint(node.argumentValue(1), tokens)))
}

@MainActor @inline(never)
private func view625(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).listRowSeparator((valueArgument_Visibility(node.argumentValue(1), tokens) ?? value_Visibility(0, tokens)), edges: (valueArgument_VerticalEdge_Set(node.argumentValue(2), tokens) ?? .all)))
}

@MainActor @inline(never)
private func view626(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).listRowSeparatorTint(valueArgument_Color(node.argumentValue(1), tokens), edges: (valueArgument_VerticalEdge_Set(node.argumentValue(2), tokens) ?? .all)))
}

@MainActor @inline(never)
private func view627(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).listSectionSeparator((valueArgument_Visibility(node.argumentValue(1), tokens) ?? value_Visibility(0, tokens)), edges: (valueArgument_VerticalEdge_Set(node.argumentValue(2), tokens) ?? .all)))
}

@MainActor @inline(never)
private func view628(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).listSectionSeparatorTint(valueArgument_Color(node.argumentValue(1), tokens), edges: (valueArgument_VerticalEdge_Set(node.argumentValue(2), tokens) ?? .all)))
}

@MainActor @inline(never)
private func view629(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    switch node.int(1) ?? 0 {
    case 1: return AnyView(renderView(node.view(0), tokens).listStyle(.bordered))
    case 2: return AnyView(renderView(node.view(0), tokens).listStyle(.inset))
    case 3: return AnyView(renderView(node.view(0), tokens).listStyle(.plain))
    case 4: return AnyView(renderView(node.view(0), tokens).listStyle(.sidebar))
    default: return AnyView(renderView(node.view(0), tokens).listStyle(.automatic))
    }
}

@MainActor @inline(never)
private func view630(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).luminanceToAlpha())
}

@MainActor @inline(never)
private func view632(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).mask(alignment: (valueArgument_Alignment(node.argumentValue(1), tokens) ?? .center), { ChildViews(nodes: node.views(2), tokens: tokens) }))
}

@MainActor @inline(never)
private func view633(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).menuActionDismissBehavior((valueArgument_MenuActionDismissBehavior(node.argumentValue(1), tokens) ?? value_MenuActionDismissBehavior(0, tokens))))
}

@MainActor @inline(never)
private func view634(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).menuIndicator((valueArgument_Visibility(node.argumentValue(1), tokens) ?? value_Visibility(0, tokens))))
}

@MainActor @inline(never)
private func view635(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).menuOrder((valueArgument_MenuOrder(node.argumentValue(1), tokens) ?? value_MenuOrder(0, tokens))))
}

@MainActor @inline(never)
private func view636(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    switch node.int(1) ?? 0 {
    case 1: return AnyView(renderView(node.view(0), tokens).menuStyle(.borderedButton))
    case 2: return AnyView(renderView(node.view(0), tokens).menuStyle(.borderlessButton))
    case 3: return AnyView(renderView(node.view(0), tokens).menuStyle(.button))
    default: return AnyView(renderView(node.view(0), tokens).menuStyle(.automatic))
    }
}

@MainActor @inline(never)
private func view637(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).minimumScaleFactor((node.cgFloat(1) ?? 0)))
}

@MainActor @inline(never)
private func view638(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).monospaced((node.bool(1) ?? true)))
}

@MainActor @inline(never)
private func view639(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).monospacedDigit())
}

@MainActor @inline(never)
private func view640(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).moveDisabled((node.bool(1) ?? false)))
}

@MainActor @inline(never)
private func view641(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).multilineTextAlignment((valueArgument_TextAlignment(node.argumentValue(1), tokens) ?? value_TextAlignment(0, tokens))))
}

@MainActor @inline(never)
private func view642(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).navigationLinkIndicatorVisibility((valueArgument_Visibility(node.argumentValue(1), tokens) ?? value_Visibility(0, tokens))))
}

@MainActor @inline(never)
private func view643(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).navigationSplitViewColumnWidth((node.cgFloat(1) ?? 0)))
}

@MainActor @inline(never)
private func view644(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).navigationSplitViewColumnWidth(min: node.cgFloat(1), ideal: (node.cgFloat(2) ?? 0), max: node.cgFloat(3)))
}

@MainActor @inline(never)
private func view645(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    switch node.int(1) ?? 0 {
    case 1: return AnyView(renderView(node.view(0), tokens).navigationSplitViewStyle(.balanced))
    case 2: return AnyView(renderView(node.view(0), tokens).navigationSplitViewStyle(.prominentDetail))
    default: return AnyView(renderView(node.view(0), tokens).navigationSplitViewStyle(.automatic))
    }
}

@MainActor @inline(never)
private func view646(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    switch node.int(1) ?? 0 {
    case 1: return AnyView(renderView(node.view(0), tokens).navigationViewStyle(.columns))
    default: return AnyView(renderView(node.view(0), tokens).navigationViewStyle(.automatic))
    }
}

@MainActor @inline(never)
private func view648(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).offset(x: (node.cgFloat(1) ?? 0), y: (node.cgFloat(2) ?? 0)))
}

@MainActor @inline(never)
private func view649(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).onAppear())
}

@MainActor @inline(never)
private func view650(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).onDisappear())
}

@MainActor @inline(never)
private func view651(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).opacity((node.double(1) ?? 0)))
}

@MainActor @inline(never)
private func view653(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).overlay((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), ignoresSafeAreaEdges: (valueArgument_Edge_Set(node.argumentValue(2), tokens) ?? .all)))
}

@MainActor @inline(never)
private func view654(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).overlay((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), in: shapeArgument(node.view(2), tokens)))
}

@MainActor @inline(never)
private func view655(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).overlay(alignment: (valueArgument_Alignment(node.argumentValue(1), tokens) ?? .center), content: { ChildViews(nodes: node.views(2), tokens: tokens) }))
}

@MainActor @inline(never)
private func view656(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).padding((node.cgFloat(1) ?? 0)))
}

@MainActor @inline(never)
private func view658(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).padding((valueArgument_Edge_Set(node.argumentValue(1), tokens) ?? .all), node.cgFloat(2)))
}

@MainActor @inline(never)
private func view659(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).paletteSelectionEffect((valueArgument_PaletteSelectionEffect(node.argumentValue(1), tokens) ?? value_PaletteSelectionEffect(0, tokens))))
}

@MainActor @inline(never)
private func view660(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    switch node.int(1) ?? 0 {
    case 1: return AnyView(renderView(node.view(0), tokens).pickerStyle(.inline))
    case 2: return AnyView(renderView(node.view(0), tokens).pickerStyle(.menu))
    case 3: return AnyView(renderView(node.view(0), tokens).pickerStyle(.palette))
    case 4: return AnyView(renderView(node.view(0), tokens).pickerStyle(.radioGroup))
    case 5: return AnyView(renderView(node.view(0), tokens).pickerStyle(.segmented))
    default: return AnyView(renderView(node.view(0), tokens).pickerStyle(.automatic))
    }
}

@MainActor @inline(never)
private func view662(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).position(x: (node.cgFloat(1) ?? 0), y: (node.cgFloat(2) ?? 0)))
}

@MainActor @inline(never)
private func view663(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).privacySensitive((node.bool(1) ?? true)))
}

@MainActor @inline(never)
private func view664(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    switch node.int(1) ?? 0 {
    case 1: return AnyView(renderView(node.view(0), tokens).progressViewStyle(.circular))
    case 2: return AnyView(renderView(node.view(0), tokens).progressViewStyle(.linear))
    default: return AnyView(renderView(node.view(0), tokens).progressViewStyle(.automatic))
    }
}

@MainActor @inline(never)
private func view665(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).redacted(reason: (valueArgument_RedactionReasons(node.argumentValue(1), tokens) ?? value_RedactionReasons(0, tokens))))
}

@MainActor @inline(never)
private func view666(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).rotationEffect((valueArgument_Angle(node.argumentValue(1), tokens) ?? value_Angle(0, tokens)), anchor: (valueArgument_UnitPoint(node.argumentValue(2), tokens) ?? .center)))
}

@MainActor @inline(never)
private func view667(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).safeAreaInset(edge: (valueArgument_HorizontalEdge(node.argumentValue(1), tokens) ?? value_HorizontalEdge(0, tokens)), alignment: (valueArgument_VerticalAlignment(node.argumentValue(2), tokens) ?? .center), spacing: node.cgFloat(3), content: { ChildViews(nodes: node.views(4), tokens: tokens) }))
}

@MainActor @inline(never)
private func view668(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).safeAreaInset(edge: (valueArgument_VerticalEdge(node.argumentValue(1), tokens) ?? value_VerticalEdge(0, tokens)), alignment: (valueArgument_HorizontalAlignment(node.argumentValue(2), tokens) ?? .center), spacing: node.cgFloat(3), content: { ChildViews(nodes: node.views(4), tokens: tokens) }))
}

@MainActor @inline(never)
private func view669(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).safeAreaPadding((node.cgFloat(1) ?? 0)))
}

@MainActor @inline(never)
private func view671(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).safeAreaPadding((valueArgument_Edge_Set(node.argumentValue(1), tokens) ?? .all), node.cgFloat(2)))
}

@MainActor @inline(never)
private func view672(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).saturation((node.double(1) ?? 0)))
}

@MainActor @inline(never)
private func view673(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).scaleEffect((node.cgFloat(1) ?? 0), anchor: (valueArgument_UnitPoint(node.argumentValue(2), tokens) ?? .center)))
}

@MainActor @inline(never)
private func view675(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).scaleEffect(x: (node.cgFloat(1) ?? 1.0), y: (node.cgFloat(2) ?? 1.0), anchor: (valueArgument_UnitPoint(node.argumentValue(3), tokens) ?? .center)))
}

@MainActor @inline(never)
private func view676(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).scaledToFill())
}

@MainActor @inline(never)
private func view677(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).scaledToFit())
}

@MainActor @inline(never)
private func view678(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).scenePadding((valueArgument_Edge_Set(node.argumentValue(1), tokens) ?? .all)))
}

@MainActor @inline(never)
private func view679(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).scenePadding((valueArgument_ScenePadding(node.argumentValue(1), tokens) ?? value_ScenePadding(0, tokens)), edges: (valueArgument_Edge_Set(node.argumentValue(2), tokens) ?? .all)))
}

@MainActor @inline(never)
private func view680(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).scrollBounceBehavior((valueArgument_ScrollBounceBehavior(node.argumentValue(1), tokens) ?? value_ScrollBounceBehavior(0, tokens)), axes: (valueArgument_Axis_Set(node.argumentValue(2), tokens) ?? [.vertical])))
}

@MainActor @inline(never)
private func view681(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).scrollClipDisabled((node.bool(1) ?? true)))
}

@MainActor @inline(never)
private func view682(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).scrollContentBackground((valueArgument_Visibility(node.argumentValue(1), tokens) ?? value_Visibility(0, tokens))))
}

@MainActor @inline(never)
private func view683(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).scrollDisabled((node.bool(1) ?? false)))
}

@MainActor @inline(never)
private func view684(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).scrollDismissesKeyboard((valueArgument_ScrollDismissesKeyboardMode(node.argumentValue(1), tokens) ?? value_ScrollDismissesKeyboardMode(0, tokens))))
}

@MainActor @inline(never)
private func view685(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).scrollIndicators((valueArgument_ScrollIndicatorVisibility(node.argumentValue(1), tokens) ?? value_ScrollIndicatorVisibility(0, tokens)), axes: (valueArgument_Axis_Set(node.argumentValue(2), tokens) ?? [.vertical, .horizontal])))
}

@MainActor @inline(never)
private func view686(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).scrollIndicatorsFlash(onAppear: (node.bool(1) ?? false)))
}

@MainActor @inline(never)
private func view688(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).scrollTargetLayout(isEnabled: (node.bool(1) ?? true)))
}

@MainActor @inline(never)
private func view689(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).searchCompletion((node.string(1) ?? "")))
}

@MainActor @inline(never)
private func view691(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).selectionDisabled((node.bool(1) ?? true)))
}

@MainActor @inline(never)
private func view692(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).shadow(color: (valueArgument_Color(node.argumentValue(1), tokens) ?? Color(.sRGBLinear, white: 0, opacity: 0.33)), radius: (node.cgFloat(2) ?? 0), x: (node.cgFloat(3) ?? 0), y: (node.cgFloat(4) ?? 0)))
}

@MainActor @inline(never)
private func view693(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).speechAdjustedPitch((node.double(1) ?? 0)))
}

@MainActor @inline(never)
private func view694(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).speechAlwaysIncludesPunctuation((node.bool(1) ?? true)))
}

@MainActor @inline(never)
private func view695(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).speechAnnouncementsQueued((node.bool(1) ?? true)))
}

@MainActor @inline(never)
private func view696(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).speechSpellsOutCharacters((node.bool(1) ?? true)))
}

@MainActor @inline(never)
private func view697(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).springLoadingBehavior((valueArgument_SpringLoadingBehavior(node.argumentValue(1), tokens) ?? value_SpringLoadingBehavior(0, tokens))))
}

@MainActor @inline(never)
private func view698(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).strikethrough((node.bool(1) ?? true), pattern: (valueArgument_Text_LineStyle_Pattern(node.argumentValue(2), tokens) ?? .solid), color: valueArgument_Color(node.argumentValue(3), tokens)))
}

@MainActor @inline(never)
private func view699(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).submitLabel((valueArgument_SubmitLabel(node.argumentValue(1), tokens) ?? value_SubmitLabel(0, tokens))))
}

@MainActor @inline(never)
private func view700(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).submitScope((node.bool(1) ?? true)))
}

@MainActor @inline(never)
private func view701(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).swipeActions(edge: (valueArgument_HorizontalEdge(node.argumentValue(1), tokens) ?? .trailing), allowsFullSwipe: (node.bool(2) ?? true), content: { ChildViews(nodes: node.views(3), tokens: tokens) }))
}

@MainActor @inline(never)
private func view702(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).symbolEffectsRemoved((node.bool(1) ?? true)))
}

@MainActor @inline(never)
private func view703(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).symbolRenderingMode(valueArgument_SymbolRenderingMode(node.argumentValue(1), tokens)))
}

@MainActor @inline(never)
private func view704(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).symbolVariant((valueArgument_SymbolVariants(node.argumentValue(1), tokens) ?? value_SymbolVariants(0, tokens))))
}

@MainActor @inline(never)
private func view705(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).tabItem({ ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view706(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    switch node.int(1) ?? 0 {
    default: return AnyView(renderView(node.view(0), tokens).tabViewStyle(.automatic))
    }
}

@MainActor @inline(never)
private func view707(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).tableColumnHeaders((valueArgument_Visibility(node.argumentValue(1), tokens) ?? value_Visibility(0, tokens))))
}

@MainActor @inline(never)
private func view708(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    switch node.int(1) ?? 0 {
    case 1: return AnyView(renderView(node.view(0), tokens).tableStyle(.bordered))
    case 2: return AnyView(renderView(node.view(0), tokens).tableStyle(.inset))
    default: return AnyView(renderView(node.view(0), tokens).tableStyle(.automatic))
    }
}

@MainActor @inline(never)
private func view709(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).textCase(valueArgument_Text_Case(node.argumentValue(1), tokens)))
}

@MainActor @inline(never)
private func view710(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    switch node.int(1) ?? 0 {
    case 1: return AnyView(renderView(node.view(0), tokens).textFieldStyle(.plain))
    case 2: return AnyView(renderView(node.view(0), tokens).textFieldStyle(.roundedBorder))
    case 3: return AnyView(renderView(node.view(0), tokens).textFieldStyle(.squareBorder))
    default: return AnyView(renderView(node.view(0), tokens).textFieldStyle(.automatic))
    }
}

@MainActor @inline(never)
private func view711(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).textScale((valueArgument_Text_Scale(node.argumentValue(1), tokens) ?? value_Text_Scale(0, tokens)), isEnabled: (node.bool(2) ?? true)))
}

@MainActor @inline(never)
private func view712(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).tint(valueArgument_Color(node.argumentValue(1), tokens)))
}

@MainActor @inline(never)
private func view713(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).tint(valueArgument_ColorStyleValue(node.argumentValue(1), tokens)))
}

@MainActor @inline(never)
private func view714(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    switch node.int(1) ?? 0 {
    case 1: return AnyView(renderView(node.view(0), tokens).toggleStyle(.button))
    case 2: return AnyView(renderView(node.view(0), tokens).toggleStyle(.checkbox))
    case 3: return AnyView(renderView(node.view(0), tokens).toggleStyle(.`switch`))
    default: return AnyView(renderView(node.view(0), tokens).toggleStyle(.automatic))
    }
}

@MainActor @inline(never)
private func view715(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).tracking((node.cgFloat(1) ?? 0)))
}

@MainActor @inline(never)
private func view717(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).transition((valueArgument_AnyTransition(node.argumentValue(1), tokens) ?? value_AnyTransition(0, tokens))))
}

@MainActor @inline(never)
private func view718(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).truncationMode((valueArgument_Text_TruncationMode(node.argumentValue(1), tokens) ?? value_Text_TruncationMode(0, tokens))))
}

@MainActor @inline(never)
private func view719(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).typeSelectEquivalent((node.key(1) ?? LocalizedStringKey(""))))
}

@MainActor @inline(never)
private func view720(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).typeSelectEquivalent((node.resource(1) ?? LocalizedStringResource(stringLiteral: ""))))
}

@MainActor @inline(never)
private func view721(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).typeSelectEquivalent((node.string(1) ?? "")))
}

@MainActor @inline(never)
private func view724(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).typesettingLanguage((valueArgument_TypesettingLanguage(node.argumentValue(1), tokens) ?? value_TypesettingLanguage(0, tokens)), isEnabled: (node.bool(2) ?? true)))
}

@MainActor @inline(never)
private func view725(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).underline((node.bool(1) ?? true), pattern: (valueArgument_Text_LineStyle_Pattern(node.argumentValue(2), tokens) ?? .solid), color: valueArgument_Color(node.argumentValue(3), tokens)))
}

@MainActor @inline(never)
private func view726(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).unredacted())
}

@MainActor @inline(never)
private func view727(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).zIndex((node.double(1) ?? 0)))
}

@MainActor @inline(never)
private func view728(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(ViewThatFits(in: (valueArgument_Axis_Set(node.argumentValue(0), tokens) ?? [.horizontal, .vertical]), content: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view729(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(ZStack(alignment: (valueArgument_Alignment(node.argumentValue(0), tokens) ?? .center), content: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

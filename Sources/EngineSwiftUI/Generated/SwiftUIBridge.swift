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
    case 19: return AnyShapeStyle(tokens.color("black") ?? Color.black)
    case 20: return AnyShapeStyle(tokens.color("blue") ?? Color.blue)
    case 21: return AnyShapeStyle(tokens.color("brown") ?? Color.brown)
    case 22: return AnyShapeStyle(tokens.color("clear") ?? Color.clear)
    case 23: return AnyShapeStyle(tokens.color("cyan") ?? Color.cyan)
    case 24: return AnyShapeStyle(tokens.color("gray") ?? Color.gray)
    case 25: return AnyShapeStyle(tokens.color("green") ?? Color.green)
    case 26: return AnyShapeStyle(tokens.color("indigo") ?? Color.indigo)
    case 27: return AnyShapeStyle(tokens.color("mint") ?? Color.mint)
    case 28: return AnyShapeStyle(tokens.color("orange") ?? Color.orange)
    case 29: return AnyShapeStyle(tokens.color("pink") ?? Color.pink)
    case 30: return AnyShapeStyle(tokens.color("purple") ?? Color.purple)
    case 31: return AnyShapeStyle(tokens.color("red") ?? Color.red)
    case 32: return AnyShapeStyle(tokens.color("teal") ?? Color.teal)
    case 33: return AnyShapeStyle(tokens.color("white") ?? Color.white)
    case 34: return AnyShapeStyle(tokens.color("yellow") ?? Color.yellow)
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
func renderText(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    switch node.api {
    case 211: return text211(node, tokens)
    case 212: return text212(node, tokens)
    case 213: return text213(node, tokens)
    case 215: return text215(node, tokens)
    case 216: return text216(node, tokens)
    case 217: return text217(node, tokens)
    case 218: return text218(node, tokens)
    case 219: return text219(node, tokens)
    case 220: return text220(node, tokens)
    case 221: return text221(node, tokens)
    case 222: return text222(node, tokens)
    case 223: return text223(node, tokens)
    case 224: return text224(node, tokens)
    case 225: return text225(node, tokens)
    case 226: return text226(node, tokens)
    case 232: return text232(node, tokens)
    case 233: return text233(node, tokens)
    case 234: return text234(node, tokens)
    case 235: return text235(node, tokens)
    case 236: return text236(node, tokens)
    case 237: return text237(node, tokens)
    case 238: return text238(node, tokens)
    case 239: return text239(node, tokens)
    case 240: return text240(node, tokens)
    case 241: return text241(node, tokens)
    case 242: return text242(node, tokens)
    case 243: return text243(node, tokens)
    case 244: return text244(node, tokens)
    case 245: return text245(node, tokens)
    case 247: return text247(node, tokens)
    case 248: return text248(node, tokens)
    case 249: return text249(node, tokens)
    default: return Text(verbatim: "")
    }
}

@MainActor
func renderView(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    switch node.api {
    case 13: return tokens.control(view13(node, tokens), node)
    case 16: return tokens.control(view16(node, tokens), node)
    case 19: return tokens.control(view19(node, tokens), node)
    case 22: return tokens.control(view22(node, tokens), node)
    case 32: return tokens.control(view32(node, tokens), node)
    case 33: return tokens.control(view33(node, tokens), node)
    case 36: return tokens.chart(view36(node, tokens))
    case 75: return view75(node, tokens)
    case 77: return view77(node, tokens)
    case 78: return view78(node, tokens)
    case 79: return view79(node, tokens)
    case 81: return view81(node, tokens)
    case 83: return view83(node, tokens)
    case 85: return view85(node, tokens)
    case 86: return view86(node, tokens)
    case 88: return view88(node, tokens)
    case 93: return view93(node, tokens)
    case 94: return view94(node, tokens)
    case 95: return view95(node, tokens)
    case 97: return view97(node, tokens)
    case 101: return view101(node, tokens)
    case 103: return view103(node, tokens)
    case 104: return view104(node, tokens)
    case 106: return view106(node, tokens)
    case 107: return view107(node, tokens)
    case 108: return view108(node, tokens)
    case 109: return view109(node, tokens)
    case 110: return view110(node, tokens)
    case 114: return view114(node, tokens)
    case 116: return view116(node, tokens)
    case 117: return view117(node, tokens)
    case 119: return view119(node, tokens)
    case 125: return view125(node, tokens)
    case 126: return view126(node, tokens)
    case 130: return view130(node, tokens)
    case 131: return view131(node, tokens)
    case 132: return view132(node, tokens)
    case 134: return view134(node, tokens)
    case 135: return view135(node, tokens)
    case 137: return view137(node, tokens)
    case 142: return view142(node, tokens)
    case 143: return view143(node, tokens)
    case 144: return view144(node, tokens)
    case 146: return view146(node, tokens)
    case 147: return view147(node, tokens)
    case 150: return view150(node, tokens)
    case 151: return view151(node, tokens)
    case 152: return view152(node, tokens)
    case 155: return view155(node, tokens)
    case 161: return view161(node, tokens)
    case 172: return view172(node, tokens)
    case 174: return view174(node, tokens)
    case 175: return view175(node, tokens)
    case 178: return view178(node, tokens)
    case 181: return view181(node, tokens)
    case 186: return view186(node, tokens)
    case 189: return view189(node, tokens)
    case 208: return view208(node, tokens)
    case 209: return view209(node, tokens)
    case 210: return view210(node, tokens)
    case 250: return tokens.control(view250(node, tokens), node)
    case 251: return tokens.control(view251(node, tokens), node)
    case 263: return tokens.control(view263(node, tokens), node)
    case 264: return tokens.control(view264(node, tokens), node)
    case 282: return tokens.control(view282(node, tokens), node)
    case 283: return tokens.control(view283(node, tokens), node)
    case 288: return tokens.control(view288(node, tokens), node)
    case 294: return tokens.control(view294(node, tokens), node)
    case 305: return tokens.control(view305(node, tokens), node)
    case 307: return view307(node, tokens)
    case 308: return view308(node, tokens)
    case 309: return view309(node, tokens)
    case 310: return view310(node, tokens)
    case 311: return view311(node, tokens)
    case 312: return view312(node, tokens)
    case 313: return view313(node, tokens)
    case 314: return view314(node, tokens)
    case 315: return view315(node, tokens)
    case 316: return view316(node, tokens)
    case 317: return view317(node, tokens)
    case 318: return view318(node, tokens)
    case 319: return view319(node, tokens)
    case 320: return view320(node, tokens)
    case 323: return view323(node, tokens)
    case 325: return view325(node, tokens)
    case 327: return view327(node, tokens)
    case 329: return view329(node, tokens)
    case 330: return view330(node, tokens)
    case 332: return view332(node, tokens)
    case 333: return view333(node, tokens)
    case 334: return view334(node, tokens)
    case 335: return view335(node, tokens)
    case 337: return view337(node, tokens)
    case 338: return view338(node, tokens)
    case 339: return view339(node, tokens)
    case 340: return view340(node, tokens)
    case 341: return view341(node, tokens)
    case 342: return view342(node, tokens)
    case 343: return view343(node, tokens)
    case 344: return view344(node, tokens)
    case 345: return view345(node, tokens)
    case 346: return view346(node, tokens)
    case 347: return view347(node, tokens)
    case 348: return view348(node, tokens)
    case 349: return view349(node, tokens)
    case 350: return view350(node, tokens)
    case 352: return view352(node, tokens)
    case 353: return view353(node, tokens)
    case 355: return view355(node, tokens)
    case 356: return view356(node, tokens)
    case 358: return view358(node, tokens)
    case 359: return view359(node, tokens)
    case 361: return view361(node, tokens)
    case 362: return view362(node, tokens)
    case 363: return view363(node, tokens)
    case 364: return view364(node, tokens)
    case 365: return view365(node, tokens)
    case 366: return view366(node, tokens)
    case 367: return view367(node, tokens)
    case 368: return view368(node, tokens)
    case 370: return view370(node, tokens)
    case 373: return view373(node, tokens)
    case 374: return view374(node, tokens)
    case 375: return view375(node, tokens)
    case 376: return view376(node, tokens)
    case 377: return view377(node, tokens)
    case 378: return view378(node, tokens)
    case 379: return view379(node, tokens)
    case 380: return view380(node, tokens)
    case 381: return view381(node, tokens)
    case 382: return view382(node, tokens)
    case 383: return view383(node, tokens)
    case 385: return view385(node, tokens)
    case 386: return view386(node, tokens)
    case 387: return view387(node, tokens)
    case 388: return view388(node, tokens)
    case 389: return view389(node, tokens)
    case 392: return view392(node, tokens)
    case 393: return view393(node, tokens)
    case 394: return view394(node, tokens)
    case 395: return view395(node, tokens)
    case 398: return view398(node, tokens)
    case 399: return view399(node, tokens)
    case 402: return view402(node, tokens)
    case 403: return view403(node, tokens)
    case 404: return view404(node, tokens)
    case 405: return view405(node, tokens)
    case 406: return view406(node, tokens)
    case 407: return view407(node, tokens)
    case 408: return view408(node, tokens)
    case 409: return view409(node, tokens)
    case 410: return view410(node, tokens)
    case 411: return view411(node, tokens)
    case 412: return view412(node, tokens)
    case 413: return view413(node, tokens)
    case 414: return view414(node, tokens)
    case 415: return view415(node, tokens)
    case 416: return view416(node, tokens)
    case 417: return view417(node, tokens)
    case 418: return view418(node, tokens)
    case 419: return view419(node, tokens)
    case 420: return view420(node, tokens)
    case 421: return view421(node, tokens)
    case 422: return view422(node, tokens)
    case 423: return view423(node, tokens)
    case 424: return view424(node, tokens)
    case 425: return view425(node, tokens)
    case 426: return view426(node, tokens)
    case 428: return view428(node, tokens)
    case 429: return view429(node, tokens)
    case 430: return view430(node, tokens)
    case 431: return view431(node, tokens)
    case 432: return view432(node, tokens)
    case 433: return view433(node, tokens)
    case 434: return view434(node, tokens)
    case 435: return view435(node, tokens)
    case 436: return view436(node, tokens)
    case 437: return view437(node, tokens)
    case 438: return view438(node, tokens)
    case 439: return view439(node, tokens)
    case 440: return view440(node, tokens)
    case 441: return view441(node, tokens)
    case 442: return view442(node, tokens)
    case 443: return view443(node, tokens)
    case 445: return view445(node, tokens)
    case 446: return view446(node, tokens)
    case 447: return view447(node, tokens)
    case 448: return view448(node, tokens)
    case 449: return view449(node, tokens)
    case 450: return view450(node, tokens)
    case 451: return view451(node, tokens)
    case 452: return view452(node, tokens)
    case 454: return view454(node, tokens)
    case 455: return view455(node, tokens)
    case 456: return view456(node, tokens)
    case 457: return view457(node, tokens)
    case 458: return view458(node, tokens)
    case 459: return view459(node, tokens)
    case 460: return view460(node, tokens)
    case 461: return view461(node, tokens)
    case 462: return view462(node, tokens)
    case 463: return view463(node, tokens)
    case 464: return view464(node, tokens)
    case 465: return view465(node, tokens)
    case 467: return view467(node, tokens)
    case 468: return view468(node, tokens)
    case 469: return view469(node, tokens)
    case 470: return view470(node, tokens)
    case 472: return view472(node, tokens)
    case 474: return view474(node, tokens)
    case 475: return view475(node, tokens)
    case 477: return view477(node, tokens)
    case 478: return view478(node, tokens)
    case 480: return view480(node, tokens)
    case 481: return view481(node, tokens)
    case 482: return view482(node, tokens)
    case 483: return view483(node, tokens)
    case 484: return view484(node, tokens)
    case 485: return view485(node, tokens)
    case 486: return view486(node, tokens)
    case 488: return view488(node, tokens)
    case 489: return view489(node, tokens)
    case 490: return view490(node, tokens)
    case 492: return view492(node, tokens)
    case 493: return view493(node, tokens)
    case 494: return view494(node, tokens)
    case 495: return view495(node, tokens)
    case 496: return view496(node, tokens)
    case 497: return view497(node, tokens)
    case 498: return view498(node, tokens)
    case 499: return view499(node, tokens)
    case 500: return view500(node, tokens)
    case 501: return view501(node, tokens)
    case 502: return view502(node, tokens)
    case 503: return view503(node, tokens)
    case 505: return view505(node, tokens)
    case 506: return view506(node, tokens)
    case 508: return view508(node, tokens)
    case 509: return view509(node, tokens)
    case 510: return view510(node, tokens)
    case 511: return view511(node, tokens)
    case 512: return view512(node, tokens)
    case 513: return view513(node, tokens)
    case 514: return view514(node, tokens)
    case 515: return view515(node, tokens)
    case 516: return view516(node, tokens)
    case 517: return view517(node, tokens)
    case 518: return view518(node, tokens)
    case 519: return view519(node, tokens)
    case 520: return view520(node, tokens)
    case 521: return view521(node, tokens)
    case 522: return view522(node, tokens)
    case 523: return view523(node, tokens)
    case 524: return view524(node, tokens)
    case 525: return view525(node, tokens)
    case 526: return view526(node, tokens)
    case 527: return view527(node, tokens)
    case 528: return view528(node, tokens)
    case 530: return view530(node, tokens)
    case 531: return view531(node, tokens)
    case 532: return view532(node, tokens)
    case 533: return view533(node, tokens)
    case 537: return view537(node, tokens)
    case 538: return view538(node, tokens)
    case 539: return view539(node, tokens)
    case 540: return view540(node, tokens)
    case 541: return view541(node, tokens)
    case 542: return view542(node, tokens)
    default: return AnyView(SpecialView(node: node, tokens: tokens))
    }
}

@MainActor
func renderChartContent(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch node.api {
    case 0: return chart0(node, tokens)
    case 1: return chart1(node, tokens)
    case 2: return chart2(node, tokens)
    case 3: return chart3(node, tokens)
    case 4: return chart4(node, tokens)
    case 5: return chart5(node, tokens)
    case 6: return chart6(node, tokens)
    case 7: return chart7(node, tokens)
    case 8: return chart8(node, tokens)
    case 9: return chart9(node, tokens)
    case 10: return chart10(node, tokens)
    case 11: return chart11(node, tokens)
    case 12: return chart12(node, tokens)
    case 37: return chart37(node, tokens)
    case 38: return chart38(node, tokens)
    case 39: return chart39(node, tokens)
    case 40: return chart40(node, tokens)
    case 42: return chart42(node, tokens)
    case 43: return chart43(node, tokens)
    case 45: return chart45(node, tokens)
    case 47: return chart47(node, tokens)
    case 49: return chart49(node, tokens)
    case 50: return chart50(node, tokens)
    case 51: return chart51(node, tokens)
    case 53: return chart53(node, tokens)
    case 54: return chart54(node, tokens)
    case 55: return chart55(node, tokens)
    case 56: return chart56(node, tokens)
    case 58: return chart58(node, tokens)
    case 59: return chart59(node, tokens)
    case 61: return chart61(node, tokens)
    case 62: return chart62(node, tokens)
    case 63: return chart63(node, tokens)
    case 64: return chart64(node, tokens)
    case 65: return chart65(node, tokens)
    case 66: return chart66(node, tokens)
    case 67: return chart67(node, tokens)
    case 69: return chart69(node, tokens)
    case 70: return chart70(node, tokens)
    case 71: return chart71(node, tokens)
    case 73: return chart73(node, tokens)
    case 74: return chart74(node, tokens)
    case 153: return chart153(node, tokens)
    case 154: return chart154(node, tokens)
    case 190: return chart190(node, tokens)
    case 191: return chart191(node, tokens)
    case 192: return chart192(node, tokens)
    case 193: return chart193(node, tokens)
    case 194: return chart194(node, tokens)
    case 195: return chart195(node, tokens)
    case 196: return chart196(node, tokens)
    case 197: return chart197(node, tokens)
    case 198: return chart198(node, tokens)
    case 199: return chart199(node, tokens)
    case 200: return chart200(node, tokens)
    case 201: return chart201(node, tokens)
    case 202: return chart202(node, tokens)
    case 203: return chart203(node, tokens)
    case 204: return chart204(node, tokens)
    case 205: return chart205(node, tokens)
    case 206: return chart206(node, tokens)
    case 207: return chart207(node, tokens)
    default: return specialChartContent(node, tokens)
    }
}

@MainActor @inline(never)
private func chart0(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch (node.plottableKind(0), node.plottableKind(1), node.plottableKind(2)) {
    case (.string, .string, .string): return AnyChartContent(AreaMark(x: node.plottable(0, as: String.self), y: node.plottable(1, as: String.self), series: node.plottable(2, as: String.self), stacking: (node.int(3).map { value_MarkStackingMethod($0, tokens) } ?? .standard)))
    case (.string, .string, .int): return AnyChartContent(AreaMark(x: node.plottable(0, as: String.self), y: node.plottable(1, as: String.self), series: node.plottable(2, as: Int.self), stacking: (node.int(3).map { value_MarkStackingMethod($0, tokens) } ?? .standard)))
    case (.string, .string, .double): return AnyChartContent(AreaMark(x: node.plottable(0, as: String.self), y: node.plottable(1, as: String.self), series: node.plottable(2, as: Double.self), stacking: (node.int(3).map { value_MarkStackingMethod($0, tokens) } ?? .standard)))
    case (.string, .int, .string): return AnyChartContent(AreaMark(x: node.plottable(0, as: String.self), y: node.plottable(1, as: Int.self), series: node.plottable(2, as: String.self), stacking: (node.int(3).map { value_MarkStackingMethod($0, tokens) } ?? .standard)))
    case (.string, .int, .int): return AnyChartContent(AreaMark(x: node.plottable(0, as: String.self), y: node.plottable(1, as: Int.self), series: node.plottable(2, as: Int.self), stacking: (node.int(3).map { value_MarkStackingMethod($0, tokens) } ?? .standard)))
    case (.string, .int, .double): return AnyChartContent(AreaMark(x: node.plottable(0, as: String.self), y: node.plottable(1, as: Int.self), series: node.plottable(2, as: Double.self), stacking: (node.int(3).map { value_MarkStackingMethod($0, tokens) } ?? .standard)))
    case (.string, .double, .string): return AnyChartContent(AreaMark(x: node.plottable(0, as: String.self), y: node.plottable(1, as: Double.self), series: node.plottable(2, as: String.self), stacking: (node.int(3).map { value_MarkStackingMethod($0, tokens) } ?? .standard)))
    case (.string, .double, .int): return AnyChartContent(AreaMark(x: node.plottable(0, as: String.self), y: node.plottable(1, as: Double.self), series: node.plottable(2, as: Int.self), stacking: (node.int(3).map { value_MarkStackingMethod($0, tokens) } ?? .standard)))
    case (.string, .double, .double): return AnyChartContent(AreaMark(x: node.plottable(0, as: String.self), y: node.plottable(1, as: Double.self), series: node.plottable(2, as: Double.self), stacking: (node.int(3).map { value_MarkStackingMethod($0, tokens) } ?? .standard)))
    case (.int, .string, .string): return AnyChartContent(AreaMark(x: node.plottable(0, as: Int.self), y: node.plottable(1, as: String.self), series: node.plottable(2, as: String.self), stacking: (node.int(3).map { value_MarkStackingMethod($0, tokens) } ?? .standard)))
    case (.int, .string, .int): return AnyChartContent(AreaMark(x: node.plottable(0, as: Int.self), y: node.plottable(1, as: String.self), series: node.plottable(2, as: Int.self), stacking: (node.int(3).map { value_MarkStackingMethod($0, tokens) } ?? .standard)))
    case (.int, .string, .double): return AnyChartContent(AreaMark(x: node.plottable(0, as: Int.self), y: node.plottable(1, as: String.self), series: node.plottable(2, as: Double.self), stacking: (node.int(3).map { value_MarkStackingMethod($0, tokens) } ?? .standard)))
    case (.int, .int, .string): return AnyChartContent(AreaMark(x: node.plottable(0, as: Int.self), y: node.plottable(1, as: Int.self), series: node.plottable(2, as: String.self), stacking: (node.int(3).map { value_MarkStackingMethod($0, tokens) } ?? .standard)))
    case (.int, .int, .int): return AnyChartContent(AreaMark(x: node.plottable(0, as: Int.self), y: node.plottable(1, as: Int.self), series: node.plottable(2, as: Int.self), stacking: (node.int(3).map { value_MarkStackingMethod($0, tokens) } ?? .standard)))
    case (.int, .int, .double): return AnyChartContent(AreaMark(x: node.plottable(0, as: Int.self), y: node.plottable(1, as: Int.self), series: node.plottable(2, as: Double.self), stacking: (node.int(3).map { value_MarkStackingMethod($0, tokens) } ?? .standard)))
    case (.int, .double, .string): return AnyChartContent(AreaMark(x: node.plottable(0, as: Int.self), y: node.plottable(1, as: Double.self), series: node.plottable(2, as: String.self), stacking: (node.int(3).map { value_MarkStackingMethod($0, tokens) } ?? .standard)))
    case (.int, .double, .int): return AnyChartContent(AreaMark(x: node.plottable(0, as: Int.self), y: node.plottable(1, as: Double.self), series: node.plottable(2, as: Int.self), stacking: (node.int(3).map { value_MarkStackingMethod($0, tokens) } ?? .standard)))
    case (.int, .double, .double): return AnyChartContent(AreaMark(x: node.plottable(0, as: Int.self), y: node.plottable(1, as: Double.self), series: node.plottable(2, as: Double.self), stacking: (node.int(3).map { value_MarkStackingMethod($0, tokens) } ?? .standard)))
    case (.double, .string, .string): return AnyChartContent(AreaMark(x: node.plottable(0, as: Double.self), y: node.plottable(1, as: String.self), series: node.plottable(2, as: String.self), stacking: (node.int(3).map { value_MarkStackingMethod($0, tokens) } ?? .standard)))
    case (.double, .string, .int): return AnyChartContent(AreaMark(x: node.plottable(0, as: Double.self), y: node.plottable(1, as: String.self), series: node.plottable(2, as: Int.self), stacking: (node.int(3).map { value_MarkStackingMethod($0, tokens) } ?? .standard)))
    case (.double, .string, .double): return AnyChartContent(AreaMark(x: node.plottable(0, as: Double.self), y: node.plottable(1, as: String.self), series: node.plottable(2, as: Double.self), stacking: (node.int(3).map { value_MarkStackingMethod($0, tokens) } ?? .standard)))
    case (.double, .int, .string): return AnyChartContent(AreaMark(x: node.plottable(0, as: Double.self), y: node.plottable(1, as: Int.self), series: node.plottable(2, as: String.self), stacking: (node.int(3).map { value_MarkStackingMethod($0, tokens) } ?? .standard)))
    case (.double, .int, .int): return AnyChartContent(AreaMark(x: node.plottable(0, as: Double.self), y: node.plottable(1, as: Int.self), series: node.plottable(2, as: Int.self), stacking: (node.int(3).map { value_MarkStackingMethod($0, tokens) } ?? .standard)))
    case (.double, .int, .double): return AnyChartContent(AreaMark(x: node.plottable(0, as: Double.self), y: node.plottable(1, as: Int.self), series: node.plottable(2, as: Double.self), stacking: (node.int(3).map { value_MarkStackingMethod($0, tokens) } ?? .standard)))
    case (.double, .double, .string): return AnyChartContent(AreaMark(x: node.plottable(0, as: Double.self), y: node.plottable(1, as: Double.self), series: node.plottable(2, as: String.self), stacking: (node.int(3).map { value_MarkStackingMethod($0, tokens) } ?? .standard)))
    case (.double, .double, .int): return AnyChartContent(AreaMark(x: node.plottable(0, as: Double.self), y: node.plottable(1, as: Double.self), series: node.plottable(2, as: Int.self), stacking: (node.int(3).map { value_MarkStackingMethod($0, tokens) } ?? .standard)))
    default: return AnyChartContent(AreaMark(x: node.plottable(0, as: Double.self), y: node.plottable(1, as: Double.self), series: node.plottable(2, as: Double.self), stacking: (node.int(3).map { value_MarkStackingMethod($0, tokens) } ?? .standard)))
    }
}

@MainActor @inline(never)
private func chart1(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch (node.plottableKind(0), node.plottableKind(1)) {
    case (.string, .string): return AnyChartContent(AreaMark(x: node.plottable(0, as: String.self), y: node.plottable(1, as: String.self), stacking: (node.int(2).map { value_MarkStackingMethod($0, tokens) } ?? .standard)))
    case (.string, .int): return AnyChartContent(AreaMark(x: node.plottable(0, as: String.self), y: node.plottable(1, as: Int.self), stacking: (node.int(2).map { value_MarkStackingMethod($0, tokens) } ?? .standard)))
    case (.string, .double): return AnyChartContent(AreaMark(x: node.plottable(0, as: String.self), y: node.plottable(1, as: Double.self), stacking: (node.int(2).map { value_MarkStackingMethod($0, tokens) } ?? .standard)))
    case (.int, .string): return AnyChartContent(AreaMark(x: node.plottable(0, as: Int.self), y: node.plottable(1, as: String.self), stacking: (node.int(2).map { value_MarkStackingMethod($0, tokens) } ?? .standard)))
    case (.int, .int): return AnyChartContent(AreaMark(x: node.plottable(0, as: Int.self), y: node.plottable(1, as: Int.self), stacking: (node.int(2).map { value_MarkStackingMethod($0, tokens) } ?? .standard)))
    case (.int, .double): return AnyChartContent(AreaMark(x: node.plottable(0, as: Int.self), y: node.plottable(1, as: Double.self), stacking: (node.int(2).map { value_MarkStackingMethod($0, tokens) } ?? .standard)))
    case (.double, .string): return AnyChartContent(AreaMark(x: node.plottable(0, as: Double.self), y: node.plottable(1, as: String.self), stacking: (node.int(2).map { value_MarkStackingMethod($0, tokens) } ?? .standard)))
    case (.double, .int): return AnyChartContent(AreaMark(x: node.plottable(0, as: Double.self), y: node.plottable(1, as: Int.self), stacking: (node.int(2).map { value_MarkStackingMethod($0, tokens) } ?? .standard)))
    default: return AnyChartContent(AreaMark(x: node.plottable(0, as: Double.self), y: node.plottable(1, as: Double.self), stacking: (node.int(2).map { value_MarkStackingMethod($0, tokens) } ?? .standard)))
    }
}

@MainActor @inline(never)
private func chart2(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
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
private func chart3(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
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
private func chart4(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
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
private func chart5(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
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
private func chart6(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch (node.plottableKind(0), node.plottableKind(1)) {
    case (.string, .string): return AnyChartContent(BarMark(x: node.plottable(0, as: String.self), y: node.plottable(1, as: String.self), width: (node.int(2).map { value_MarkDimension($0, tokens) } ?? .automatic), height: (node.int(3).map { value_MarkDimension($0, tokens) } ?? .automatic), stacking: (node.int(4).map { value_MarkStackingMethod($0, tokens) } ?? .standard)))
    case (.string, .int): return AnyChartContent(BarMark(x: node.plottable(0, as: String.self), y: node.plottable(1, as: Int.self), width: (node.int(2).map { value_MarkDimension($0, tokens) } ?? .automatic), height: (node.int(3).map { value_MarkDimension($0, tokens) } ?? .automatic), stacking: (node.int(4).map { value_MarkStackingMethod($0, tokens) } ?? .standard)))
    case (.string, .double): return AnyChartContent(BarMark(x: node.plottable(0, as: String.self), y: node.plottable(1, as: Double.self), width: (node.int(2).map { value_MarkDimension($0, tokens) } ?? .automatic), height: (node.int(3).map { value_MarkDimension($0, tokens) } ?? .automatic), stacking: (node.int(4).map { value_MarkStackingMethod($0, tokens) } ?? .standard)))
    case (.int, .string): return AnyChartContent(BarMark(x: node.plottable(0, as: Int.self), y: node.plottable(1, as: String.self), width: (node.int(2).map { value_MarkDimension($0, tokens) } ?? .automatic), height: (node.int(3).map { value_MarkDimension($0, tokens) } ?? .automatic), stacking: (node.int(4).map { value_MarkStackingMethod($0, tokens) } ?? .standard)))
    case (.int, .int): return AnyChartContent(BarMark(x: node.plottable(0, as: Int.self), y: node.plottable(1, as: Int.self), width: (node.int(2).map { value_MarkDimension($0, tokens) } ?? .automatic), height: (node.int(3).map { value_MarkDimension($0, tokens) } ?? .automatic), stacking: (node.int(4).map { value_MarkStackingMethod($0, tokens) } ?? .standard)))
    case (.int, .double): return AnyChartContent(BarMark(x: node.plottable(0, as: Int.self), y: node.plottable(1, as: Double.self), width: (node.int(2).map { value_MarkDimension($0, tokens) } ?? .automatic), height: (node.int(3).map { value_MarkDimension($0, tokens) } ?? .automatic), stacking: (node.int(4).map { value_MarkStackingMethod($0, tokens) } ?? .standard)))
    case (.double, .string): return AnyChartContent(BarMark(x: node.plottable(0, as: Double.self), y: node.plottable(1, as: String.self), width: (node.int(2).map { value_MarkDimension($0, tokens) } ?? .automatic), height: (node.int(3).map { value_MarkDimension($0, tokens) } ?? .automatic), stacking: (node.int(4).map { value_MarkStackingMethod($0, tokens) } ?? .standard)))
    case (.double, .int): return AnyChartContent(BarMark(x: node.plottable(0, as: Double.self), y: node.plottable(1, as: Int.self), width: (node.int(2).map { value_MarkDimension($0, tokens) } ?? .automatic), height: (node.int(3).map { value_MarkDimension($0, tokens) } ?? .automatic), stacking: (node.int(4).map { value_MarkStackingMethod($0, tokens) } ?? .standard)))
    default: return AnyChartContent(BarMark(x: node.plottable(0, as: Double.self), y: node.plottable(1, as: Double.self), width: (node.int(2).map { value_MarkDimension($0, tokens) } ?? .automatic), height: (node.int(3).map { value_MarkDimension($0, tokens) } ?? .automatic), stacking: (node.int(4).map { value_MarkStackingMethod($0, tokens) } ?? .standard)))
    }
}

@MainActor @inline(never)
private func chart7(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch (node.plottableKind(0)) {
    case (.string): return AnyChartContent(BarMark(x: node.plottable(0, as: String.self), yStart: node.cgFloat(1), yEnd: node.cgFloat(2), width: (node.int(3).map { value_MarkDimension($0, tokens) } ?? .automatic), stacking: (node.int(4).map { value_MarkStackingMethod($0, tokens) } ?? .standard)))
    case (.int): return AnyChartContent(BarMark(x: node.plottable(0, as: Int.self), yStart: node.cgFloat(1), yEnd: node.cgFloat(2), width: (node.int(3).map { value_MarkDimension($0, tokens) } ?? .automatic), stacking: (node.int(4).map { value_MarkStackingMethod($0, tokens) } ?? .standard)))
    default: return AnyChartContent(BarMark(x: node.plottable(0, as: Double.self), yStart: node.cgFloat(1), yEnd: node.cgFloat(2), width: (node.int(3).map { value_MarkDimension($0, tokens) } ?? .automatic), stacking: (node.int(4).map { value_MarkStackingMethod($0, tokens) } ?? .standard)))
    }
}

@MainActor @inline(never)
private func chart8(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch (node.plottableKind(0), node.plottableKind(1)) {
    case (.string, .string): return AnyChartContent(BarMark(x: node.plottable(0, as: String.self), yStart: node.plottable(1, as: String.self), yEnd: node.plottable(2, as: String.self), width: (node.int(3).map { value_MarkDimension($0, tokens) } ?? .automatic)))
    case (.string, .int): return AnyChartContent(BarMark(x: node.plottable(0, as: String.self), yStart: node.plottable(1, as: Int.self), yEnd: node.plottable(2, as: Int.self), width: (node.int(3).map { value_MarkDimension($0, tokens) } ?? .automatic)))
    case (.string, .double): return AnyChartContent(BarMark(x: node.plottable(0, as: String.self), yStart: node.plottable(1, as: Double.self), yEnd: node.plottable(2, as: Double.self), width: (node.int(3).map { value_MarkDimension($0, tokens) } ?? .automatic)))
    case (.int, .string): return AnyChartContent(BarMark(x: node.plottable(0, as: Int.self), yStart: node.plottable(1, as: String.self), yEnd: node.plottable(2, as: String.self), width: (node.int(3).map { value_MarkDimension($0, tokens) } ?? .automatic)))
    case (.int, .int): return AnyChartContent(BarMark(x: node.plottable(0, as: Int.self), yStart: node.plottable(1, as: Int.self), yEnd: node.plottable(2, as: Int.self), width: (node.int(3).map { value_MarkDimension($0, tokens) } ?? .automatic)))
    case (.int, .double): return AnyChartContent(BarMark(x: node.plottable(0, as: Int.self), yStart: node.plottable(1, as: Double.self), yEnd: node.plottable(2, as: Double.self), width: (node.int(3).map { value_MarkDimension($0, tokens) } ?? .automatic)))
    case (.double, .string): return AnyChartContent(BarMark(x: node.plottable(0, as: Double.self), yStart: node.plottable(1, as: String.self), yEnd: node.plottable(2, as: String.self), width: (node.int(3).map { value_MarkDimension($0, tokens) } ?? .automatic)))
    case (.double, .int): return AnyChartContent(BarMark(x: node.plottable(0, as: Double.self), yStart: node.plottable(1, as: Int.self), yEnd: node.plottable(2, as: Int.self), width: (node.int(3).map { value_MarkDimension($0, tokens) } ?? .automatic)))
    default: return AnyChartContent(BarMark(x: node.plottable(0, as: Double.self), yStart: node.plottable(1, as: Double.self), yEnd: node.plottable(2, as: Double.self), width: (node.int(3).map { value_MarkDimension($0, tokens) } ?? .automatic)))
    }
}

@MainActor @inline(never)
private func chart9(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch (node.plottableKind(2)) {
    case (.string): return AnyChartContent(BarMark(xStart: node.cgFloat(0), xEnd: node.cgFloat(1), y: node.plottable(2, as: String.self), height: (node.int(3).map { value_MarkDimension($0, tokens) } ?? .automatic), stacking: (node.int(4).map { value_MarkStackingMethod($0, tokens) } ?? .standard)))
    case (.int): return AnyChartContent(BarMark(xStart: node.cgFloat(0), xEnd: node.cgFloat(1), y: node.plottable(2, as: Int.self), height: (node.int(3).map { value_MarkDimension($0, tokens) } ?? .automatic), stacking: (node.int(4).map { value_MarkStackingMethod($0, tokens) } ?? .standard)))
    default: return AnyChartContent(BarMark(xStart: node.cgFloat(0), xEnd: node.cgFloat(1), y: node.plottable(2, as: Double.self), height: (node.int(3).map { value_MarkDimension($0, tokens) } ?? .automatic), stacking: (node.int(4).map { value_MarkStackingMethod($0, tokens) } ?? .standard)))
    }
}

@MainActor @inline(never)
private func chart10(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch (node.plottableKind(2)) {
    case (.string): return AnyChartContent(BarMark(xStart: node.cgFloat(0), xEnd: node.cgFloat(1), yStart: node.plottable(2, as: String.self), yEnd: node.plottable(3, as: String.self)))
    case (.int): return AnyChartContent(BarMark(xStart: node.cgFloat(0), xEnd: node.cgFloat(1), yStart: node.plottable(2, as: Int.self), yEnd: node.plottable(3, as: Int.self)))
    default: return AnyChartContent(BarMark(xStart: node.cgFloat(0), xEnd: node.cgFloat(1), yStart: node.plottable(2, as: Double.self), yEnd: node.plottable(3, as: Double.self)))
    }
}

@MainActor @inline(never)
private func chart11(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch (node.plottableKind(0), node.plottableKind(2)) {
    case (.string, .string): return AnyChartContent(BarMark(xStart: node.plottable(0, as: String.self), xEnd: node.plottable(1, as: String.self), y: node.plottable(2, as: String.self), height: (node.int(3).map { value_MarkDimension($0, tokens) } ?? .automatic)))
    case (.string, .int): return AnyChartContent(BarMark(xStart: node.plottable(0, as: String.self), xEnd: node.plottable(1, as: String.self), y: node.plottable(2, as: Int.self), height: (node.int(3).map { value_MarkDimension($0, tokens) } ?? .automatic)))
    case (.string, .double): return AnyChartContent(BarMark(xStart: node.plottable(0, as: String.self), xEnd: node.plottable(1, as: String.self), y: node.plottable(2, as: Double.self), height: (node.int(3).map { value_MarkDimension($0, tokens) } ?? .automatic)))
    case (.int, .string): return AnyChartContent(BarMark(xStart: node.plottable(0, as: Int.self), xEnd: node.plottable(1, as: Int.self), y: node.plottable(2, as: String.self), height: (node.int(3).map { value_MarkDimension($0, tokens) } ?? .automatic)))
    case (.int, .int): return AnyChartContent(BarMark(xStart: node.plottable(0, as: Int.self), xEnd: node.plottable(1, as: Int.self), y: node.plottable(2, as: Int.self), height: (node.int(3).map { value_MarkDimension($0, tokens) } ?? .automatic)))
    case (.int, .double): return AnyChartContent(BarMark(xStart: node.plottable(0, as: Int.self), xEnd: node.plottable(1, as: Int.self), y: node.plottable(2, as: Double.self), height: (node.int(3).map { value_MarkDimension($0, tokens) } ?? .automatic)))
    case (.double, .string): return AnyChartContent(BarMark(xStart: node.plottable(0, as: Double.self), xEnd: node.plottable(1, as: Double.self), y: node.plottable(2, as: String.self), height: (node.int(3).map { value_MarkDimension($0, tokens) } ?? .automatic)))
    case (.double, .int): return AnyChartContent(BarMark(xStart: node.plottable(0, as: Double.self), xEnd: node.plottable(1, as: Double.self), y: node.plottable(2, as: Int.self), height: (node.int(3).map { value_MarkDimension($0, tokens) } ?? .automatic)))
    default: return AnyChartContent(BarMark(xStart: node.plottable(0, as: Double.self), xEnd: node.plottable(1, as: Double.self), y: node.plottable(2, as: Double.self), height: (node.int(3).map { value_MarkDimension($0, tokens) } ?? .automatic)))
    }
}

@MainActor @inline(never)
private func chart12(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch (node.plottableKind(0)) {
    case (.string): return AnyChartContent(BarMark(xStart: node.plottable(0, as: String.self), xEnd: node.plottable(1, as: String.self), yStart: node.cgFloat(2), yEnd: node.cgFloat(3)))
    case (.int): return AnyChartContent(BarMark(xStart: node.plottable(0, as: Int.self), xEnd: node.plottable(1, as: Int.self), yStart: node.cgFloat(2), yEnd: node.cgFloat(3)))
    default: return AnyChartContent(BarMark(xStart: node.plottable(0, as: Double.self), xEnd: node.plottable(1, as: Double.self), yStart: node.cgFloat(2), yEnd: node.cgFloat(3)))
    }
}

@MainActor @inline(never)
private func view13(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Button((node.key(0) ?? LocalizedStringKey("")), action: { tokens.perform(node.action(1)) }))
}

@MainActor @inline(never)
private func view16(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Button((node.key(0) ?? LocalizedStringKey("")), role: node.int(1).map { value_ButtonRole($0, tokens) }, action: { tokens.perform(node.action(2)) }))
}

@MainActor @inline(never)
private func view19(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Button((node.string(0) ?? ""), action: { tokens.perform(node.action(1)) }))
}

@MainActor @inline(never)
private func view22(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Button((node.string(0) ?? ""), role: node.int(1).map { value_ButtonRole($0, tokens) }, action: { tokens.perform(node.action(2)) }))
}

@MainActor @inline(never)
private func view32(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Button(action: { tokens.perform(node.action(0)) }, label: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view33(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Button(role: node.int(0).map { value_ButtonRole($0, tokens) }, action: { tokens.perform(node.action(1)) }, label: { ChildViews(nodes: node.views(2), tokens: tokens) }))
}

@MainActor @inline(never)
private func view36(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Chart(content: { ChartChildren(nodes: node.views(0), tokens: tokens) }))
}

@MainActor @inline(never)
private func chart37(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    AnyChartContent(renderChartContent(node.view(0), tokens).accessibilityHidden((node.bool(1) ?? false)))
}

@MainActor @inline(never)
private func chart38(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    AnyChartContent(renderChartContent(node.view(0), tokens).accessibilityIdentifier((node.string(1) ?? "")))
}

@MainActor @inline(never)
private func chart39(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    AnyChartContent(renderChartContent(node.view(0), tokens).accessibilityLabel((node.key(1) ?? LocalizedStringKey(""))))
}

@MainActor @inline(never)
private func chart40(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    AnyChartContent(renderChartContent(node.view(0), tokens).accessibilityLabel((node.string(1) ?? "")))
}

@MainActor @inline(never)
private func chart42(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    AnyChartContent(renderChartContent(node.view(0), tokens).accessibilityValue((node.key(1) ?? LocalizedStringKey(""))))
}

@MainActor @inline(never)
private func chart43(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    AnyChartContent(renderChartContent(node.view(0), tokens).accessibilityValue((node.string(1) ?? "")))
}

@MainActor @inline(never)
private func chart45(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    AnyChartContent(renderChartContent(node.view(0), tokens).alignsMarkStylesWithPlotArea((node.bool(1) ?? true)))
}

@MainActor @inline(never)
private func chart47(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    AnyChartContent(renderChartContent(node.view(0), tokens).annotation(position: (node.int(1).map { value_AnnotationPosition($0, tokens) } ?? .automatic), alignment: (node.int(2).map { value_Alignment($0, tokens) } ?? .center), spacing: node.cgFloat(3), content: { ChildViews(nodes: node.views(4), tokens: tokens) }))
}

@MainActor @inline(never)
private func chart49(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    AnyChartContent(renderChartContent(node.view(0), tokens).annotation(position: (node.int(1).map { value_AnnotationPosition($0, tokens) } ?? .automatic), alignment: (node.int(2).map { value_Alignment($0, tokens) } ?? .center), spacing: node.cgFloat(3), overflowResolution: (node.int(4).map { value_AnnotationOverflowResolution($0, tokens) } ?? value_AnnotationOverflowResolution(0, tokens)), content: { ChildViews(nodes: node.views(5), tokens: tokens) }))
}

@MainActor @inline(never)
private func chart50(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    AnyChartContent(renderChartContent(node.view(0), tokens).blur(radius: (node.cgFloat(1) ?? 0)))
}

@MainActor @inline(never)
private func chart51(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    AnyChartContent(renderChartContent(node.view(0), tokens).compositingLayer())
}

@MainActor @inline(never)
private func chart53(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    AnyChartContent(renderChartContent(node.view(0), tokens).cornerRadius((node.cgFloat(1) ?? 0), style: (node.int(2).map { value_RoundedCornerStyle($0, tokens) } ?? .continuous)))
}

@MainActor @inline(never)
private func chart54(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    AnyChartContent(renderChartContent(node.view(0), tokens).foregroundStyle((node.int(1).map { value_AnyShapeStyleValue($0, tokens) } ?? value_AnyShapeStyleValue(0, tokens))))
}

@MainActor @inline(never)
private func chart55(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch (node.plottableKind(1)) {
    case (.string): return AnyChartContent(renderChartContent(node.view(0), tokens).foregroundStyle(by: node.plottable(1, as: String.self)))
    case (.int): return AnyChartContent(renderChartContent(node.view(0), tokens).foregroundStyle(by: node.plottable(1, as: Int.self)))
    default: return AnyChartContent(renderChartContent(node.view(0), tokens).foregroundStyle(by: node.plottable(1, as: Double.self)))
    }
}

@MainActor @inline(never)
private func chart56(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    AnyChartContent(renderChartContent(node.view(0), tokens).interpolationMethod((node.int(1).map { value_InterpolationMethod($0, tokens) } ?? value_InterpolationMethod(0, tokens))))
}

@MainActor @inline(never)
private func chart58(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch (node.plottableKind(1)) {
    case (.string): return AnyChartContent(renderChartContent(node.view(0), tokens).lineStyle(by: node.plottable(1, as: String.self)))
    case (.int): return AnyChartContent(renderChartContent(node.view(0), tokens).lineStyle(by: node.plottable(1, as: Int.self)))
    default: return AnyChartContent(renderChartContent(node.view(0), tokens).lineStyle(by: node.plottable(1, as: Double.self)))
    }
}

@MainActor @inline(never)
private func chart59(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    AnyChartContent(renderChartContent(node.view(0), tokens).mask(content: { ChartChildren(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func chart61(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    AnyChartContent(renderChartContent(node.view(0), tokens).offset(x: (node.cgFloat(1) ?? 0), y: (node.cgFloat(2) ?? 0)))
}

@MainActor @inline(never)
private func chart62(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    AnyChartContent(renderChartContent(node.view(0), tokens).offset(x: (node.cgFloat(1) ?? 0), yStart: (node.cgFloat(2) ?? 0), yEnd: (node.cgFloat(3) ?? 0)))
}

@MainActor @inline(never)
private func chart63(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    AnyChartContent(renderChartContent(node.view(0), tokens).offset(xStart: (node.cgFloat(1) ?? 0), xEnd: (node.cgFloat(2) ?? 0), y: (node.cgFloat(3) ?? 0)))
}

@MainActor @inline(never)
private func chart64(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    AnyChartContent(renderChartContent(node.view(0), tokens).offset(xStart: (node.cgFloat(1) ?? 0), xEnd: (node.cgFloat(2) ?? 0), yStart: (node.cgFloat(3) ?? 0), yEnd: (node.cgFloat(4) ?? 0)))
}

@MainActor @inline(never)
private func chart65(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    AnyChartContent(renderChartContent(node.view(0), tokens).opacity((node.double(1) ?? 0)))
}

@MainActor @inline(never)
private func chart66(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch (node.plottableKind(1)) {
    case (.string): return AnyChartContent(renderChartContent(node.view(0), tokens).position(by: node.plottable(1, as: String.self), axis: node.int(2).map { value_Axis($0, tokens) }, span: (node.int(3).map { value_MarkDimension($0, tokens) } ?? .automatic)))
    case (.int): return AnyChartContent(renderChartContent(node.view(0), tokens).position(by: node.plottable(1, as: Int.self), axis: node.int(2).map { value_Axis($0, tokens) }, span: (node.int(3).map { value_MarkDimension($0, tokens) } ?? .automatic)))
    default: return AnyChartContent(renderChartContent(node.view(0), tokens).position(by: node.plottable(1, as: Double.self), axis: node.int(2).map { value_Axis($0, tokens) }, span: (node.int(3).map { value_MarkDimension($0, tokens) } ?? .automatic)))
    }
}

@MainActor @inline(never)
private func chart67(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    AnyChartContent(renderChartContent(node.view(0), tokens).shadow(color: (node.int(1).map { value_Color($0, tokens) } ?? Color(.sRGBLinear, white: 0, opacity: 0.33)), radius: (node.cgFloat(2) ?? 0), x: (node.cgFloat(3) ?? 0), y: (node.cgFloat(4) ?? 0)))
}

@MainActor @inline(never)
private func chart69(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch (node.plottableKind(1)) {
    case (.string): return AnyChartContent(renderChartContent(node.view(0), tokens).symbol(by: node.plottable(1, as: String.self)))
    case (.int): return AnyChartContent(renderChartContent(node.view(0), tokens).symbol(by: node.plottable(1, as: Int.self)))
    default: return AnyChartContent(renderChartContent(node.view(0), tokens).symbol(by: node.plottable(1, as: Double.self)))
    }
}

@MainActor @inline(never)
private func chart70(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    AnyChartContent(renderChartContent(node.view(0), tokens).symbol(symbol: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func chart71(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    AnyChartContent(renderChartContent(node.view(0), tokens).symbolSize((node.cgFloat(1) ?? 0)))
}

@MainActor @inline(never)
private func chart73(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch (node.plottableKind(1)) {
    case (.string): return AnyChartContent(renderChartContent(node.view(0), tokens).symbolSize(by: node.plottable(1, as: String.self)))
    case (.int): return AnyChartContent(renderChartContent(node.view(0), tokens).symbolSize(by: node.plottable(1, as: Int.self)))
    default: return AnyChartContent(renderChartContent(node.view(0), tokens).symbolSize(by: node.plottable(1, as: Double.self)))
    }
}

@MainActor @inline(never)
private func chart74(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    AnyChartContent(renderChartContent(node.view(0), tokens).zIndex((node.double(1) ?? 0)))
}

@MainActor @inline(never)
private func view75(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Color((node.string(0) ?? "")))
}

@MainActor @inline(never)
private func view77(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Color((node.int(0).map { value_Color_RGBColorSpace($0, tokens) } ?? .sRGB), red: (node.double(1) ?? 0), green: (node.double(2) ?? 0), blue: (node.double(3) ?? 0), opacity: (node.double(4) ?? 1)))
}

@MainActor @inline(never)
private func view78(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Color((node.int(0).map { value_Color_RGBColorSpace($0, tokens) } ?? .sRGB), white: (node.double(1) ?? 0), opacity: (node.double(2) ?? 1)))
}

@MainActor @inline(never)
private func view79(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Color((node.int(0).map { value_ShapeStyleColor($0, tokens) } ?? value_ShapeStyleColor(0, tokens))))
}

@MainActor @inline(never)
private func view81(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Color(hue: (node.double(0) ?? 0), saturation: (node.double(1) ?? 0), brightness: (node.double(2) ?? 0), opacity: (node.double(3) ?? 1)))
}

@MainActor @inline(never)
private func view83(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(ControlGroup((node.key(0) ?? LocalizedStringKey("")), content: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view85(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(ControlGroup((node.key(0) ?? LocalizedStringKey("")), systemImage: (node.string(1) ?? ""), content: { ChildViews(nodes: node.views(2), tokens: tokens) }))
}

@MainActor @inline(never)
private func view86(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(ControlGroup((node.string(0) ?? ""), content: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view88(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(ControlGroup((node.string(0) ?? ""), systemImage: (node.string(1) ?? ""), content: { ChildViews(nodes: node.views(2), tokens: tokens) }))
}

@MainActor @inline(never)
private func view93(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(ControlGroup(content: { ChildViews(nodes: node.views(0), tokens: tokens) }))
}

@MainActor @inline(never)
private func view94(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(ControlGroup(content: { ChildViews(nodes: node.views(0), tokens: tokens) }, label: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view95(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(DisclosureGroup((node.key(0) ?? LocalizedStringKey("")), content: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view97(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(DisclosureGroup((node.string(0) ?? ""), content: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view101(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(DisclosureGroup(content: { ChildViews(nodes: node.views(0), tokens: tokens) }, label: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view103(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Divider())
}

@MainActor @inline(never)
private func view104(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(EmptyView())
}

@MainActor @inline(never)
private func view106(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Form(content: { ChildViews(nodes: node.views(0), tokens: tokens) }))
}

@MainActor @inline(never)
private func view107(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Grid(alignment: (node.int(0).map { value_Alignment($0, tokens) } ?? .center), horizontalSpacing: node.cgFloat(1), verticalSpacing: node.cgFloat(2), content: { ChildViews(nodes: node.views(3), tokens: tokens) }))
}

@MainActor @inline(never)
private func view108(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(GridRow(alignment: node.int(0).map { value_VerticalAlignment($0, tokens) }, content: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view109(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(GroupBox((node.key(0) ?? LocalizedStringKey("")), content: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view110(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(GroupBox((node.string(0) ?? ""), content: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view114(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(GroupBox(content: { ChildViews(nodes: node.views(0), tokens: tokens) }, label: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view116(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(HStack(alignment: (node.int(0).map { value_VerticalAlignment($0, tokens) } ?? .center), spacing: node.cgFloat(1), content: { ChildViews(nodes: node.views(2), tokens: tokens) }))
}

@MainActor @inline(never)
private func view117(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Image((node.string(0) ?? "")))
}

@MainActor @inline(never)
private func view119(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Image((node.string(0) ?? ""), variableValue: node.double(1)))
}

@MainActor @inline(never)
private func view125(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Image(decorative: (node.string(0) ?? "")))
}

@MainActor @inline(never)
private func view126(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Image(decorative: (node.string(0) ?? ""), variableValue: node.double(1)))
}

@MainActor @inline(never)
private func view130(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Image(systemName: (node.string(0) ?? "")))
}

@MainActor @inline(never)
private func view131(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Image(systemName: (node.string(0) ?? ""), variableValue: node.double(1)))
}

@MainActor @inline(never)
private func view132(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Label((node.key(0) ?? LocalizedStringKey("")), image: (node.string(1) ?? "")))
}

@MainActor @inline(never)
private func view134(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Label((node.key(0) ?? LocalizedStringKey("")), systemImage: (node.string(1) ?? "")))
}

@MainActor @inline(never)
private func view135(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Label((node.string(0) ?? ""), image: (node.string(1) ?? "")))
}

@MainActor @inline(never)
private func view137(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Label((node.string(0) ?? ""), systemImage: (node.string(1) ?? "")))
}

@MainActor @inline(never)
private func view142(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Label(title: { ChildViews(nodes: node.views(0), tokens: tokens) }, icon: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view143(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(LabeledContent((node.key(0) ?? LocalizedStringKey("")), content: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view144(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(LabeledContent((node.key(0) ?? LocalizedStringKey("")), value: (node.string(1) ?? "")))
}

@MainActor @inline(never)
private func view146(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(LabeledContent((node.string(0) ?? ""), content: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view147(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(LabeledContent((node.string(0) ?? ""), value: (node.string(1) ?? "")))
}

@MainActor @inline(never)
private func view150(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(LabeledContent(content: { ChildViews(nodes: node.views(0), tokens: tokens) }, label: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view151(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(LazyHStack(alignment: (node.int(0).map { value_VerticalAlignment($0, tokens) } ?? .center), spacing: node.cgFloat(1), pinnedViews: (node.int(2).map { value_PinnedScrollableViews($0, tokens) } ?? .init()), content: { ChildViews(nodes: node.views(3), tokens: tokens) }))
}

@MainActor @inline(never)
private func view152(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(LazyVStack(alignment: (node.int(0).map { value_HorizontalAlignment($0, tokens) } ?? .center), spacing: node.cgFloat(1), pinnedViews: (node.int(2).map { value_PinnedScrollableViews($0, tokens) } ?? .init()), content: { ChildViews(nodes: node.views(3), tokens: tokens) }))
}

@MainActor @inline(never)
private func chart153(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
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
private func chart154(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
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
private func view155(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Menu((node.key(0) ?? LocalizedStringKey("")), content: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view161(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Menu((node.string(0) ?? ""), content: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view172(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Menu(content: { ChildViews(nodes: node.views(0), tokens: tokens) }, label: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view174(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(MenuButton((node.key(0) ?? LocalizedStringKey("")), content: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view175(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(MenuButton((node.string(0) ?? ""), content: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view178(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(NavigationLink((node.key(0) ?? LocalizedStringKey("")), destination: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view181(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(NavigationLink((node.string(0) ?? ""), destination: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view186(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(NavigationLink(destination: { ChildViews(nodes: node.views(0), tokens: tokens) }, label: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view189(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(NavigationStack(root: { ChildViews(nodes: node.views(0), tokens: tokens) }))
}

@MainActor @inline(never)
private func chart190(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch (node.plottableKind(1)) {
    case (.string): return AnyChartContent(PointMark(x: node.cgFloat(0), y: node.plottable(1, as: String.self)))
    case (.int): return AnyChartContent(PointMark(x: node.cgFloat(0), y: node.plottable(1, as: Int.self)))
    default: return AnyChartContent(PointMark(x: node.cgFloat(0), y: node.plottable(1, as: Double.self)))
    }
}

@MainActor @inline(never)
private func chart191(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch (node.plottableKind(0)) {
    case (.string): return AnyChartContent(PointMark(x: node.plottable(0, as: String.self), y: node.cgFloat(1)))
    case (.int): return AnyChartContent(PointMark(x: node.plottable(0, as: Int.self), y: node.cgFloat(1)))
    default: return AnyChartContent(PointMark(x: node.plottable(0, as: Double.self), y: node.cgFloat(1)))
    }
}

@MainActor @inline(never)
private func chart192(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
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
private func chart193(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch (node.plottableKind(0), node.plottableKind(1)) {
    case (.string, .string): return AnyChartContent(RectangleMark(x: node.plottable(0, as: String.self), y: node.plottable(1, as: String.self), width: (node.int(2).map { value_MarkDimension($0, tokens) } ?? .automatic), height: (node.int(3).map { value_MarkDimension($0, tokens) } ?? .automatic)))
    case (.string, .int): return AnyChartContent(RectangleMark(x: node.plottable(0, as: String.self), y: node.plottable(1, as: Int.self), width: (node.int(2).map { value_MarkDimension($0, tokens) } ?? .automatic), height: (node.int(3).map { value_MarkDimension($0, tokens) } ?? .automatic)))
    case (.string, .double): return AnyChartContent(RectangleMark(x: node.plottable(0, as: String.self), y: node.plottable(1, as: Double.self), width: (node.int(2).map { value_MarkDimension($0, tokens) } ?? .automatic), height: (node.int(3).map { value_MarkDimension($0, tokens) } ?? .automatic)))
    case (.int, .string): return AnyChartContent(RectangleMark(x: node.plottable(0, as: Int.self), y: node.plottable(1, as: String.self), width: (node.int(2).map { value_MarkDimension($0, tokens) } ?? .automatic), height: (node.int(3).map { value_MarkDimension($0, tokens) } ?? .automatic)))
    case (.int, .int): return AnyChartContent(RectangleMark(x: node.plottable(0, as: Int.self), y: node.plottable(1, as: Int.self), width: (node.int(2).map { value_MarkDimension($0, tokens) } ?? .automatic), height: (node.int(3).map { value_MarkDimension($0, tokens) } ?? .automatic)))
    case (.int, .double): return AnyChartContent(RectangleMark(x: node.plottable(0, as: Int.self), y: node.plottable(1, as: Double.self), width: (node.int(2).map { value_MarkDimension($0, tokens) } ?? .automatic), height: (node.int(3).map { value_MarkDimension($0, tokens) } ?? .automatic)))
    case (.double, .string): return AnyChartContent(RectangleMark(x: node.plottable(0, as: Double.self), y: node.plottable(1, as: String.self), width: (node.int(2).map { value_MarkDimension($0, tokens) } ?? .automatic), height: (node.int(3).map { value_MarkDimension($0, tokens) } ?? .automatic)))
    case (.double, .int): return AnyChartContent(RectangleMark(x: node.plottable(0, as: Double.self), y: node.plottable(1, as: Int.self), width: (node.int(2).map { value_MarkDimension($0, tokens) } ?? .automatic), height: (node.int(3).map { value_MarkDimension($0, tokens) } ?? .automatic)))
    default: return AnyChartContent(RectangleMark(x: node.plottable(0, as: Double.self), y: node.plottable(1, as: Double.self), width: (node.int(2).map { value_MarkDimension($0, tokens) } ?? .automatic), height: (node.int(3).map { value_MarkDimension($0, tokens) } ?? .automatic)))
    }
}

@MainActor @inline(never)
private func chart194(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch (node.plottableKind(0)) {
    case (.string): return AnyChartContent(RectangleMark(x: node.plottable(0, as: String.self), yStart: node.cgFloat(1), yEnd: node.cgFloat(2), width: (node.int(3).map { value_MarkDimension($0, tokens) } ?? .automatic)))
    case (.int): return AnyChartContent(RectangleMark(x: node.plottable(0, as: Int.self), yStart: node.cgFloat(1), yEnd: node.cgFloat(2), width: (node.int(3).map { value_MarkDimension($0, tokens) } ?? .automatic)))
    default: return AnyChartContent(RectangleMark(x: node.plottable(0, as: Double.self), yStart: node.cgFloat(1), yEnd: node.cgFloat(2), width: (node.int(3).map { value_MarkDimension($0, tokens) } ?? .automatic)))
    }
}

@MainActor @inline(never)
private func chart195(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch (node.plottableKind(0), node.plottableKind(1)) {
    case (.string, .string): return AnyChartContent(RectangleMark(x: node.plottable(0, as: String.self), yStart: node.plottable(1, as: String.self), yEnd: node.plottable(2, as: String.self), width: (node.int(3).map { value_MarkDimension($0, tokens) } ?? .automatic)))
    case (.string, .int): return AnyChartContent(RectangleMark(x: node.plottable(0, as: String.self), yStart: node.plottable(1, as: Int.self), yEnd: node.plottable(2, as: Int.self), width: (node.int(3).map { value_MarkDimension($0, tokens) } ?? .automatic)))
    case (.string, .double): return AnyChartContent(RectangleMark(x: node.plottable(0, as: String.self), yStart: node.plottable(1, as: Double.self), yEnd: node.plottable(2, as: Double.self), width: (node.int(3).map { value_MarkDimension($0, tokens) } ?? .automatic)))
    case (.int, .string): return AnyChartContent(RectangleMark(x: node.plottable(0, as: Int.self), yStart: node.plottable(1, as: String.self), yEnd: node.plottable(2, as: String.self), width: (node.int(3).map { value_MarkDimension($0, tokens) } ?? .automatic)))
    case (.int, .int): return AnyChartContent(RectangleMark(x: node.plottable(0, as: Int.self), yStart: node.plottable(1, as: Int.self), yEnd: node.plottable(2, as: Int.self), width: (node.int(3).map { value_MarkDimension($0, tokens) } ?? .automatic)))
    case (.int, .double): return AnyChartContent(RectangleMark(x: node.plottable(0, as: Int.self), yStart: node.plottable(1, as: Double.self), yEnd: node.plottable(2, as: Double.self), width: (node.int(3).map { value_MarkDimension($0, tokens) } ?? .automatic)))
    case (.double, .string): return AnyChartContent(RectangleMark(x: node.plottable(0, as: Double.self), yStart: node.plottable(1, as: String.self), yEnd: node.plottable(2, as: String.self), width: (node.int(3).map { value_MarkDimension($0, tokens) } ?? .automatic)))
    case (.double, .int): return AnyChartContent(RectangleMark(x: node.plottable(0, as: Double.self), yStart: node.plottable(1, as: Int.self), yEnd: node.plottable(2, as: Int.self), width: (node.int(3).map { value_MarkDimension($0, tokens) } ?? .automatic)))
    default: return AnyChartContent(RectangleMark(x: node.plottable(0, as: Double.self), yStart: node.plottable(1, as: Double.self), yEnd: node.plottable(2, as: Double.self), width: (node.int(3).map { value_MarkDimension($0, tokens) } ?? .automatic)))
    }
}

@MainActor @inline(never)
private func chart196(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch (node.plottableKind(2)) {
    case (.string): return AnyChartContent(RectangleMark(xStart: node.cgFloat(0), xEnd: node.cgFloat(1), y: node.plottable(2, as: String.self), height: (node.int(3).map { value_MarkDimension($0, tokens) } ?? .automatic)))
    case (.int): return AnyChartContent(RectangleMark(xStart: node.cgFloat(0), xEnd: node.cgFloat(1), y: node.plottable(2, as: Int.self), height: (node.int(3).map { value_MarkDimension($0, tokens) } ?? .automatic)))
    default: return AnyChartContent(RectangleMark(xStart: node.cgFloat(0), xEnd: node.cgFloat(1), y: node.plottable(2, as: Double.self), height: (node.int(3).map { value_MarkDimension($0, tokens) } ?? .automatic)))
    }
}

@MainActor @inline(never)
private func chart197(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    AnyChartContent(RectangleMark(xStart: node.cgFloat(0), xEnd: node.cgFloat(1), yStart: node.cgFloat(2), yEnd: node.cgFloat(3)))
}

@MainActor @inline(never)
private func chart198(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch (node.plottableKind(2)) {
    case (.string): return AnyChartContent(RectangleMark(xStart: node.cgFloat(0), xEnd: node.cgFloat(1), yStart: node.plottable(2, as: String.self), yEnd: node.plottable(3, as: String.self)))
    case (.int): return AnyChartContent(RectangleMark(xStart: node.cgFloat(0), xEnd: node.cgFloat(1), yStart: node.plottable(2, as: Int.self), yEnd: node.plottable(3, as: Int.self)))
    default: return AnyChartContent(RectangleMark(xStart: node.cgFloat(0), xEnd: node.cgFloat(1), yStart: node.plottable(2, as: Double.self), yEnd: node.plottable(3, as: Double.self)))
    }
}

@MainActor @inline(never)
private func chart199(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch (node.plottableKind(0), node.plottableKind(2)) {
    case (.string, .string): return AnyChartContent(RectangleMark(xStart: node.plottable(0, as: String.self), xEnd: node.plottable(1, as: String.self), y: node.plottable(2, as: String.self), height: (node.int(3).map { value_MarkDimension($0, tokens) } ?? .automatic)))
    case (.string, .int): return AnyChartContent(RectangleMark(xStart: node.plottable(0, as: String.self), xEnd: node.plottable(1, as: String.self), y: node.plottable(2, as: Int.self), height: (node.int(3).map { value_MarkDimension($0, tokens) } ?? .automatic)))
    case (.string, .double): return AnyChartContent(RectangleMark(xStart: node.plottable(0, as: String.self), xEnd: node.plottable(1, as: String.self), y: node.plottable(2, as: Double.self), height: (node.int(3).map { value_MarkDimension($0, tokens) } ?? .automatic)))
    case (.int, .string): return AnyChartContent(RectangleMark(xStart: node.plottable(0, as: Int.self), xEnd: node.plottable(1, as: Int.self), y: node.plottable(2, as: String.self), height: (node.int(3).map { value_MarkDimension($0, tokens) } ?? .automatic)))
    case (.int, .int): return AnyChartContent(RectangleMark(xStart: node.plottable(0, as: Int.self), xEnd: node.plottable(1, as: Int.self), y: node.plottable(2, as: Int.self), height: (node.int(3).map { value_MarkDimension($0, tokens) } ?? .automatic)))
    case (.int, .double): return AnyChartContent(RectangleMark(xStart: node.plottable(0, as: Int.self), xEnd: node.plottable(1, as: Int.self), y: node.plottable(2, as: Double.self), height: (node.int(3).map { value_MarkDimension($0, tokens) } ?? .automatic)))
    case (.double, .string): return AnyChartContent(RectangleMark(xStart: node.plottable(0, as: Double.self), xEnd: node.plottable(1, as: Double.self), y: node.plottable(2, as: String.self), height: (node.int(3).map { value_MarkDimension($0, tokens) } ?? .automatic)))
    case (.double, .int): return AnyChartContent(RectangleMark(xStart: node.plottable(0, as: Double.self), xEnd: node.plottable(1, as: Double.self), y: node.plottable(2, as: Int.self), height: (node.int(3).map { value_MarkDimension($0, tokens) } ?? .automatic)))
    default: return AnyChartContent(RectangleMark(xStart: node.plottable(0, as: Double.self), xEnd: node.plottable(1, as: Double.self), y: node.plottable(2, as: Double.self), height: (node.int(3).map { value_MarkDimension($0, tokens) } ?? .automatic)))
    }
}

@MainActor @inline(never)
private func chart200(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch (node.plottableKind(0)) {
    case (.string): return AnyChartContent(RectangleMark(xStart: node.plottable(0, as: String.self), xEnd: node.plottable(1, as: String.self), yStart: node.cgFloat(2), yEnd: node.cgFloat(3)))
    case (.int): return AnyChartContent(RectangleMark(xStart: node.plottable(0, as: Int.self), xEnd: node.plottable(1, as: Int.self), yStart: node.cgFloat(2), yEnd: node.cgFloat(3)))
    default: return AnyChartContent(RectangleMark(xStart: node.plottable(0, as: Double.self), xEnd: node.plottable(1, as: Double.self), yStart: node.cgFloat(2), yEnd: node.cgFloat(3)))
    }
}

@MainActor @inline(never)
private func chart201(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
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
private func chart202(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch (node.plottableKind(1)) {
    case (.string): return AnyChartContent(RuleMark(x: node.cgFloat(0), yStart: node.plottable(1, as: String.self), yEnd: node.plottable(2, as: String.self)))
    case (.int): return AnyChartContent(RuleMark(x: node.cgFloat(0), yStart: node.plottable(1, as: Int.self), yEnd: node.plottable(2, as: Int.self)))
    default: return AnyChartContent(RuleMark(x: node.cgFloat(0), yStart: node.plottable(1, as: Double.self), yEnd: node.plottable(2, as: Double.self)))
    }
}

@MainActor @inline(never)
private func chart203(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch (node.plottableKind(0)) {
    case (.string): return AnyChartContent(RuleMark(x: node.plottable(0, as: String.self), yStart: node.cgFloat(1), yEnd: node.cgFloat(2)))
    case (.int): return AnyChartContent(RuleMark(x: node.plottable(0, as: Int.self), yStart: node.cgFloat(1), yEnd: node.cgFloat(2)))
    default: return AnyChartContent(RuleMark(x: node.plottable(0, as: Double.self), yStart: node.cgFloat(1), yEnd: node.cgFloat(2)))
    }
}

@MainActor @inline(never)
private func chart204(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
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
private func chart205(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch (node.plottableKind(2)) {
    case (.string): return AnyChartContent(RuleMark(xStart: node.cgFloat(0), xEnd: node.cgFloat(1), y: node.plottable(2, as: String.self)))
    case (.int): return AnyChartContent(RuleMark(xStart: node.cgFloat(0), xEnd: node.cgFloat(1), y: node.plottable(2, as: Int.self)))
    default: return AnyChartContent(RuleMark(xStart: node.cgFloat(0), xEnd: node.cgFloat(1), y: node.plottable(2, as: Double.self)))
    }
}

@MainActor @inline(never)
private func chart206(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch (node.plottableKind(0)) {
    case (.string): return AnyChartContent(RuleMark(xStart: node.plottable(0, as: String.self), xEnd: node.plottable(1, as: String.self), y: node.cgFloat(2)))
    case (.int): return AnyChartContent(RuleMark(xStart: node.plottable(0, as: Int.self), xEnd: node.plottable(1, as: Int.self), y: node.cgFloat(2)))
    default: return AnyChartContent(RuleMark(xStart: node.plottable(0, as: Double.self), xEnd: node.plottable(1, as: Double.self), y: node.cgFloat(2)))
    }
}

@MainActor @inline(never)
private func chart207(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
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
private func view208(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(ScrollView((node.int(0).map { value_Axis_Set($0, tokens) } ?? .vertical), content: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view209(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(ScrollView((node.int(0).map { value_Axis_Set($0, tokens) } ?? .vertical), showsIndicators: (node.bool(1) ?? true), content: { ChildViews(nodes: node.views(2), tokens: tokens) }))
}

@MainActor @inline(never)
private func view210(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Spacer(minLength: node.cgFloat(0)))
}

@MainActor @inline(never)
private func text211(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).accessibilityHeading((node.int(1).map { value_AccessibilityHeadingLevel($0, tokens) } ?? value_AccessibilityHeadingLevel(0, tokens)))
}

@MainActor @inline(never)
private func text212(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).accessibilityLabel((node.key(1) ?? LocalizedStringKey("")))
}

@MainActor @inline(never)
private func text213(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).accessibilityLabel((node.string(1) ?? ""))
}

@MainActor @inline(never)
private func text215(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).accessibilityTextContentType((node.int(1).map { value_AccessibilityTextContentType($0, tokens) } ?? value_AccessibilityTextContentType(0, tokens)))
}

@MainActor @inline(never)
private func text216(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).baselineOffset((node.cgFloat(1) ?? 0))
}

@MainActor @inline(never)
private func text217(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).bold()
}

@MainActor @inline(never)
private func text218(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).bold((node.bool(1) ?? false))
}

@MainActor @inline(never)
private func text219(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).font(node.int(1).map { value_Font($0, tokens) })
}

@MainActor @inline(never)
private func text220(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).fontDesign(node.int(1).map { value_Font_Design($0, tokens) })
}

@MainActor @inline(never)
private func text221(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).fontWeight(node.int(1).map { value_Font_Weight($0, tokens) })
}

@MainActor @inline(never)
private func text222(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).fontWidth(node.int(1).map { value_Font_Width($0, tokens) })
}

@MainActor @inline(never)
private func text223(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).foregroundColor(node.int(1).map { value_Color($0, tokens) })
}

@MainActor @inline(never)
private func text224(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).foregroundStyle((node.int(1).map { value_AnyShapeStyleValue($0, tokens) } ?? value_AnyShapeStyleValue(0, tokens)))
}

@MainActor @inline(never)
private func text225(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    Text((node.key(0) ?? LocalizedStringKey("")), tableName: node.string(1))
}

@MainActor @inline(never)
private func text226(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    Text((node.string(0) ?? ""))
}

@MainActor @inline(never)
private func text232(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    Text(verbatim: (node.string(0) ?? ""))
}

@MainActor @inline(never)
private func text233(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).italic()
}

@MainActor @inline(never)
private func text234(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).italic((node.bool(1) ?? false))
}

@MainActor @inline(never)
private func text235(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).kerning((node.cgFloat(1) ?? 0))
}

@MainActor @inline(never)
private func text236(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).monospaced((node.bool(1) ?? true))
}

@MainActor @inline(never)
private func text237(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).monospacedDigit()
}

@MainActor @inline(never)
private func text238(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).speechAdjustedPitch((node.double(1) ?? 0))
}

@MainActor @inline(never)
private func text239(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).speechAlwaysIncludesPunctuation((node.bool(1) ?? true))
}

@MainActor @inline(never)
private func text240(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).speechAnnouncementsQueued((node.bool(1) ?? true))
}

@MainActor @inline(never)
private func text241(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).speechSpellsOutCharacters((node.bool(1) ?? true))
}

@MainActor @inline(never)
private func text242(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).strikethrough((node.bool(1) ?? true), color: node.int(2).map { value_Color($0, tokens) })
}

@MainActor @inline(never)
private func text243(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).strikethrough((node.bool(1) ?? true), pattern: (node.int(2).map { value_Text_LineStyle_Pattern($0, tokens) } ?? value_Text_LineStyle_Pattern(0, tokens)), color: node.int(3).map { value_Color($0, tokens) })
}

@MainActor @inline(never)
private func text244(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).textScale((node.int(1).map { value_Text_Scale($0, tokens) } ?? value_Text_Scale(0, tokens)), isEnabled: (node.bool(2) ?? true))
}

@MainActor @inline(never)
private func text245(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).tracking((node.cgFloat(1) ?? 0))
}

@MainActor @inline(never)
private func text247(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).typesettingLanguage((node.int(1).map { value_TypesettingLanguage($0, tokens) } ?? value_TypesettingLanguage(0, tokens)), isEnabled: (node.bool(2) ?? true))
}

@MainActor @inline(never)
private func text248(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).underline((node.bool(1) ?? true), color: node.int(2).map { value_Color($0, tokens) })
}

@MainActor @inline(never)
private func text249(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).underline((node.bool(1) ?? true), pattern: (node.int(2).map { value_Text_LineStyle_Pattern($0, tokens) } ?? value_Text_LineStyle_Pattern(0, tokens)), color: node.int(3).map { value_Color($0, tokens) })
}

@MainActor @inline(never)
private func view250(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(TextField((node.key(0) ?? LocalizedStringKey("")), text: (tokens.stringBinding(node, 1) ?? Binding.constant(""))))
}

@MainActor @inline(never)
private func view251(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(TextField((node.key(0) ?? LocalizedStringKey("")), text: (tokens.stringBinding(node, 1) ?? Binding.constant("")), axis: (node.int(2).map { value_Axis($0, tokens) } ?? value_Axis(0, tokens))))
}

@MainActor @inline(never)
private func view263(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(TextField((node.string(0) ?? ""), text: (tokens.stringBinding(node, 1) ?? Binding.constant(""))))
}

@MainActor @inline(never)
private func view264(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(TextField((node.string(0) ?? ""), text: (tokens.stringBinding(node, 1) ?? Binding.constant("")), axis: (node.int(2).map { value_Axis($0, tokens) } ?? value_Axis(0, tokens))))
}

@MainActor @inline(never)
private func view282(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(TextField(text: (tokens.stringBinding(node, 0) ?? Binding.constant("")), axis: (node.int(2).map { value_Axis($0, tokens) } ?? value_Axis(0, tokens)), label: { ChildViews(nodes: node.views(3), tokens: tokens) }))
}

@MainActor @inline(never)
private func view283(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(TextField(text: (tokens.stringBinding(node, 0) ?? Binding.constant("")), label: { ChildViews(nodes: node.views(2), tokens: tokens) }))
}

@MainActor @inline(never)
private func view288(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Toggle((node.key(0) ?? LocalizedStringKey("")), isOn: (tokens.boolBinding(node, 1) ?? Binding.constant(false))))
}

@MainActor @inline(never)
private func view294(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Toggle((node.string(0) ?? ""), isOn: (tokens.boolBinding(node, 1) ?? Binding.constant(false))))
}

@MainActor @inline(never)
private func view305(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Toggle(isOn: (tokens.boolBinding(node, 0) ?? Binding.constant(false)), label: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view307(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(VStack(alignment: (node.int(0).map { value_HorizontalAlignment($0, tokens) } ?? .center), spacing: node.cgFloat(1), content: { ChildViews(nodes: node.views(2), tokens: tokens) }))
}

@MainActor @inline(never)
private func view308(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).accentColor(node.int(1).map { value_Color($0, tokens) }))
}

@MainActor @inline(never)
private func view309(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).accessibilityActions({ ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view310(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).accessibilityChildren(children: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view311(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).accessibilityElement(children: (node.int(1).map { value_AccessibilityChildBehavior($0, tokens) } ?? .ignore)))
}

@MainActor @inline(never)
private func view312(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).accessibilityIgnoresInvertColors((node.bool(1) ?? true)))
}

@MainActor @inline(never)
private func view313(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).accessibilityRepresentation(representation: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view314(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).accessibilityShowsLargeContentViewer())
}

@MainActor @inline(never)
private func view315(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).accessibilityShowsLargeContentViewer({ ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view316(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).allowedDynamicRange(node.int(1).map { value_Image_DynamicRange($0, tokens) }))
}

@MainActor @inline(never)
private func view317(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).allowsHitTesting((node.bool(1) ?? false)))
}

@MainActor @inline(never)
private func view318(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).allowsTightening((node.bool(1) ?? false)))
}

@MainActor @inline(never)
private func view319(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).alternatingRowBackgrounds((node.int(1).map { value_AlternatingRowBackgroundBehavior($0, tokens) } ?? .enabled)))
}

@MainActor @inline(never)
private func view320(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).animation(node.int(1).map { value_Animation($0, tokens) }))
}

@MainActor @inline(never)
private func view323(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).aspectRatio(node.cgFloat(1), contentMode: (node.int(2).map { value_ContentMode($0, tokens) } ?? value_ContentMode(0, tokens))))
}

@MainActor @inline(never)
private func view325(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).autocorrectionDisabled((node.bool(1) ?? true)))
}

@MainActor @inline(never)
private func view327(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).background((node.int(1).map { value_AnyShapeStyleValue($0, tokens) } ?? value_AnyShapeStyleValue(0, tokens)), ignoresSafeAreaEdges: (node.int(2).map { value_Edge_Set($0, tokens) } ?? .all)))
}

@MainActor @inline(never)
private func view329(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).background(alignment: (node.int(1).map { value_Alignment($0, tokens) } ?? .center), content: { ChildViews(nodes: node.views(2), tokens: tokens) }))
}

@MainActor @inline(never)
private func view330(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).background(ignoresSafeAreaEdges: (node.int(1).map { value_Edge_Set($0, tokens) } ?? .all)))
}

@MainActor @inline(never)
private func view332(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).backgroundStyle((node.int(1).map { value_AnyShapeStyleValue($0, tokens) } ?? value_AnyShapeStyleValue(0, tokens))))
}

@MainActor @inline(never)
private func view333(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).badge((node.int(1) ?? 0)))
}

@MainActor @inline(never)
private func view334(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).badge(node.key(1)))
}

@MainActor @inline(never)
private func view335(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).badge(node.string(1)))
}

@MainActor @inline(never)
private func view337(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).badgeProminence((node.int(1).map { value_BadgeProminence($0, tokens) } ?? value_BadgeProminence(0, tokens))))
}

@MainActor @inline(never)
private func view338(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).baselineOffset((node.cgFloat(1) ?? 0)))
}

@MainActor @inline(never)
private func view339(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).blendMode((node.int(1).map { value_BlendMode($0, tokens) } ?? value_BlendMode(0, tokens))))
}

@MainActor @inline(never)
private func view340(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).blur(radius: (node.cgFloat(1) ?? 0), opaque: (node.bool(2) ?? false)))
}

@MainActor @inline(never)
private func view341(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).bold((node.bool(1) ?? true)))
}

@MainActor @inline(never)
private func view342(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).border((node.int(1).map { value_AnyShapeStyleValue($0, tokens) } ?? value_AnyShapeStyleValue(0, tokens)), width: (node.cgFloat(2) ?? 1)))
}

@MainActor @inline(never)
private func view343(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).brightness((node.double(1) ?? 0)))
}

@MainActor @inline(never)
private func view344(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).buttonBorderShape((node.int(1).map { value_ButtonBorderShape($0, tokens) } ?? value_ButtonBorderShape(0, tokens))))
}

@MainActor @inline(never)
private func view345(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).buttonRepeatBehavior((node.int(1).map { value_ButtonRepeatBehavior($0, tokens) } ?? value_ButtonRepeatBehavior(0, tokens))))
}

@MainActor @inline(never)
private func view346(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).chartLegend((node.int(1).map { value_Visibility($0, tokens) } ?? value_Visibility(0, tokens))))
}

@MainActor @inline(never)
private func view347(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).chartLegend(position: (node.int(1).map { value_AnnotationPosition($0, tokens) } ?? .automatic), alignment: node.int(2).map { value_Alignment($0, tokens) }, spacing: node.cgFloat(3)))
}

@MainActor @inline(never)
private func view348(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).chartLegend(position: (node.int(1).map { value_AnnotationPosition($0, tokens) } ?? .automatic), alignment: node.int(2).map { value_Alignment($0, tokens) }, spacing: node.cgFloat(3), content: { ChildViews(nodes: node.views(4), tokens: tokens) }))
}

@MainActor @inline(never)
private func view349(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).chartScrollableAxes((node.int(1).map { value_Axis_Set($0, tokens) } ?? value_Axis_Set(0, tokens))))
}

@MainActor @inline(never)
private func view350(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).chartXAxis((node.int(1).map { value_Visibility($0, tokens) } ?? value_Visibility(0, tokens))))
}

@MainActor @inline(never)
private func view352(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).chartXAxisLabel((node.key(1) ?? LocalizedStringKey("")), position: (node.int(2).map { value_AnnotationPosition($0, tokens) } ?? .automatic), alignment: node.int(3).map { value_Alignment($0, tokens) }, spacing: node.cgFloat(4)))
}

@MainActor @inline(never)
private func view353(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).chartXAxisLabel((node.string(1) ?? ""), position: (node.int(2).map { value_AnnotationPosition($0, tokens) } ?? .automatic), alignment: node.int(3).map { value_Alignment($0, tokens) }, spacing: node.cgFloat(4)))
}

@MainActor @inline(never)
private func view355(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).chartXAxisLabel(position: (node.int(1).map { value_AnnotationPosition($0, tokens) } ?? .automatic), alignment: node.int(2).map { value_Alignment($0, tokens) }, spacing: node.cgFloat(3), content: { ChildViews(nodes: node.views(4), tokens: tokens) }))
}

@MainActor @inline(never)
private func view356(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).chartYAxis((node.int(1).map { value_Visibility($0, tokens) } ?? value_Visibility(0, tokens))))
}

@MainActor @inline(never)
private func view358(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).chartYAxisLabel((node.key(1) ?? LocalizedStringKey("")), position: (node.int(2).map { value_AnnotationPosition($0, tokens) } ?? .automatic), alignment: node.int(3).map { value_Alignment($0, tokens) }, spacing: node.cgFloat(4)))
}

@MainActor @inline(never)
private func view359(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).chartYAxisLabel((node.string(1) ?? ""), position: (node.int(2).map { value_AnnotationPosition($0, tokens) } ?? .automatic), alignment: node.int(3).map { value_Alignment($0, tokens) }, spacing: node.cgFloat(4)))
}

@MainActor @inline(never)
private func view361(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).chartYAxisLabel(position: (node.int(1).map { value_AnnotationPosition($0, tokens) } ?? .automatic), alignment: node.int(2).map { value_Alignment($0, tokens) }, spacing: node.cgFloat(3), content: { ChildViews(nodes: node.views(4), tokens: tokens) }))
}

@MainActor @inline(never)
private func view362(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).clipped(antialiased: (node.bool(1) ?? false)))
}

@MainActor @inline(never)
private func view363(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).colorInvert())
}

@MainActor @inline(never)
private func view364(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).colorMultiply((node.int(1).map { value_Color($0, tokens) } ?? value_Color(0, tokens))))
}

@MainActor @inline(never)
private func view365(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).colorScheme((node.int(1).map { value_ColorScheme($0, tokens) } ?? value_ColorScheme(0, tokens))))
}

@MainActor @inline(never)
private func view366(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).compositingGroup())
}

@MainActor @inline(never)
private func view367(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).contentMargins((node.cgFloat(1) ?? 0), for: (node.int(2).map { value_ContentMarginPlacement($0, tokens) } ?? .automatic)))
}

@MainActor @inline(never)
private func view368(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).contentMargins((node.int(1).map { value_Edge_Set($0, tokens) } ?? .all), node.cgFloat(2), for: (node.int(3).map { value_ContentMarginPlacement($0, tokens) } ?? .automatic)))
}

@MainActor @inline(never)
private func view370(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).contentTransition((node.int(1).map { value_ContentTransition($0, tokens) } ?? value_ContentTransition(0, tokens))))
}

@MainActor @inline(never)
private func view373(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).contextMenu(menuItems: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view374(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).contextMenu(menuItems: { ChildViews(nodes: node.views(1), tokens: tokens) }, preview: { ChildViews(nodes: node.views(2), tokens: tokens) }))
}

@MainActor @inline(never)
private func view375(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).contrast((node.double(1) ?? 0)))
}

@MainActor @inline(never)
private func view376(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).controlSize((node.int(1).map { value_ControlSize($0, tokens) } ?? value_ControlSize(0, tokens))))
}

@MainActor @inline(never)
private func view377(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).cornerRadius((node.cgFloat(1) ?? 0), antialiased: (node.bool(2) ?? true)))
}

@MainActor @inline(never)
private func view378(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).defaultScrollAnchor(node.int(1).map { value_UnitPoint($0, tokens) }))
}

@MainActor @inline(never)
private func view379(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).deleteDisabled((node.bool(1) ?? false)))
}

@MainActor @inline(never)
private func view380(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).dialogSeverity((node.int(1).map { value_DialogSeverity($0, tokens) } ?? value_DialogSeverity(0, tokens))))
}

@MainActor @inline(never)
private func view381(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).disableAutocorrection(node.bool(1)))
}

@MainActor @inline(never)
private func view382(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).disabled((node.bool(1) ?? false)))
}

@MainActor @inline(never)
private func view383(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).drawingGroup(opaque: (node.bool(1) ?? false), colorMode: (node.int(2).map { value_ColorRenderingMode($0, tokens) } ?? .nonLinear)))
}

@MainActor @inline(never)
private func view385(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).dynamicTypeSize((node.int(1).map { value_DynamicTypeSize($0, tokens) } ?? value_DynamicTypeSize(0, tokens))))
}

@MainActor @inline(never)
private func view386(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).edgesIgnoringSafeArea((node.int(1).map { value_Edge_Set($0, tokens) } ?? value_Edge_Set(0, tokens))))
}

@MainActor @inline(never)
private func view387(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).fileDialogBrowserOptions((node.int(1).map { value_FileDialogBrowserOptions($0, tokens) } ?? value_FileDialogBrowserOptions(0, tokens))))
}

@MainActor @inline(never)
private func view388(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).fileDialogConfirmationLabel((node.key(1) ?? LocalizedStringKey(""))))
}

@MainActor @inline(never)
private func view389(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).fileDialogConfirmationLabel((node.string(1) ?? "")))
}

@MainActor @inline(never)
private func view392(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).fileDialogCustomizationID((node.string(1) ?? "")))
}

@MainActor @inline(never)
private func view393(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).fileDialogImportsUnresolvedAliases((node.bool(1) ?? false)))
}

@MainActor @inline(never)
private func view394(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).fileDialogMessage((node.key(1) ?? LocalizedStringKey(""))))
}

@MainActor @inline(never)
private func view395(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).fileDialogMessage((node.string(1) ?? "")))
}

@MainActor @inline(never)
private func view398(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).fileExporterFilenameLabel((node.key(1) ?? LocalizedStringKey(""))))
}

@MainActor @inline(never)
private func view399(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).fileExporterFilenameLabel((node.string(1) ?? "")))
}

@MainActor @inline(never)
private func view402(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).fixedSize())
}

@MainActor @inline(never)
private func view403(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).fixedSize(horizontal: (node.bool(1) ?? false), vertical: (node.bool(2) ?? false)))
}

@MainActor @inline(never)
private func view404(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).flipsForRightToLeftLayoutDirection((node.bool(1) ?? false)))
}

@MainActor @inline(never)
private func view405(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).focusEffectDisabled((node.bool(1) ?? true)))
}

@MainActor @inline(never)
private func view406(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).focusSection())
}

@MainActor @inline(never)
private func view407(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).focusable((node.bool(1) ?? true)))
}

@MainActor @inline(never)
private func view408(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).focusable((node.bool(1) ?? true), interactions: (node.int(2).map { value_FocusInteractions($0, tokens) } ?? value_FocusInteractions(0, tokens))))
}

@MainActor @inline(never)
private func view409(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).font(node.int(1).map { value_Font($0, tokens) }))
}

@MainActor @inline(never)
private func view410(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).fontDesign(node.int(1).map { value_Font_Design($0, tokens) }))
}

@MainActor @inline(never)
private func view411(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).fontWeight(node.int(1).map { value_Font_Weight($0, tokens) }))
}

@MainActor @inline(never)
private func view412(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).fontWidth(node.int(1).map { value_Font_Width($0, tokens) }))
}

@MainActor @inline(never)
private func view413(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).foregroundColor(node.int(1).map { value_Color($0, tokens) }))
}

@MainActor @inline(never)
private func view414(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).foregroundStyle((node.int(1).map { value_AnyShapeStyleValue($0, tokens) } ?? value_AnyShapeStyleValue(0, tokens))))
}

@MainActor @inline(never)
private func view415(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).foregroundStyle((node.int(1).map { value_AnyShapeStyleValue($0, tokens) } ?? value_AnyShapeStyleValue(0, tokens)), (node.int(2).map { value_AnyShapeStyleValue($0, tokens) } ?? value_AnyShapeStyleValue(0, tokens))))
}

@MainActor @inline(never)
private func view416(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).foregroundStyle((node.int(1).map { value_AnyShapeStyleValue($0, tokens) } ?? value_AnyShapeStyleValue(0, tokens)), (node.int(2).map { value_AnyShapeStyleValue($0, tokens) } ?? value_AnyShapeStyleValue(0, tokens)), (node.int(3).map { value_AnyShapeStyleValue($0, tokens) } ?? value_AnyShapeStyleValue(0, tokens))))
}

@MainActor @inline(never)
private func view417(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).frame(minWidth: node.cgFloat(1), idealWidth: node.cgFloat(2), maxWidth: node.cgFloat(3), minHeight: node.cgFloat(4), idealHeight: node.cgFloat(5), maxHeight: node.cgFloat(6), alignment: (node.int(7).map { value_Alignment($0, tokens) } ?? .center)))
}

@MainActor @inline(never)
private func view418(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).frame(width: node.cgFloat(1), height: node.cgFloat(2), alignment: (node.int(3).map { value_Alignment($0, tokens) } ?? .center)))
}

@MainActor @inline(never)
private func view419(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).geometryGroup())
}

@MainActor @inline(never)
private func view420(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).grayscale((node.double(1) ?? 0)))
}

@MainActor @inline(never)
private func view421(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).gridCellAnchor((node.int(1).map { value_UnitPoint($0, tokens) } ?? value_UnitPoint(0, tokens))))
}

@MainActor @inline(never)
private func view422(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).gridCellUnsizedAxes((node.int(1).map { value_Axis_Set($0, tokens) } ?? value_Axis_Set(0, tokens))))
}

@MainActor @inline(never)
private func view423(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).gridColumnAlignment((node.int(1).map { value_HorizontalAlignment($0, tokens) } ?? value_HorizontalAlignment(0, tokens))))
}

@MainActor @inline(never)
private func view424(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).headerProminence((node.int(1).map { value_Prominence($0, tokens) } ?? value_Prominence(0, tokens))))
}

@MainActor @inline(never)
private func view425(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).help((node.key(1) ?? LocalizedStringKey(""))))
}

@MainActor @inline(never)
private func view426(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).help((node.string(1) ?? "")))
}

@MainActor @inline(never)
private func view428(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).hidden())
}

@MainActor @inline(never)
private func view429(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).horizontalRadioGroupLayout())
}

@MainActor @inline(never)
private func view430(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).hueRotation((node.int(1).map { value_Angle($0, tokens) } ?? value_Angle(0, tokens))))
}

@MainActor @inline(never)
private func view431(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).ignoresSafeArea((node.int(1).map { value_SafeAreaRegions($0, tokens) } ?? .all), edges: (node.int(2).map { value_Edge_Set($0, tokens) } ?? .all)))
}

@MainActor @inline(never)
private func view432(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).imageScale((node.int(1).map { value_Image_Scale($0, tokens) } ?? value_Image_Scale(0, tokens))))
}

@MainActor @inline(never)
private func view433(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).inspectorColumnWidth((node.cgFloat(1) ?? 0)))
}

@MainActor @inline(never)
private func view434(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).inspectorColumnWidth(min: node.cgFloat(1), ideal: (node.cgFloat(2) ?? 0), max: node.cgFloat(3)))
}

@MainActor @inline(never)
private func view435(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).interactionActivityTrackingTag((node.string(1) ?? "")))
}

@MainActor @inline(never)
private func view436(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).invalidatableContent((node.bool(1) ?? true)))
}

@MainActor @inline(never)
private func view437(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).italic((node.bool(1) ?? true)))
}

@MainActor @inline(never)
private func view438(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).kerning((node.cgFloat(1) ?? 0)))
}

@MainActor @inline(never)
private func view439(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).labelsHidden())
}

@MainActor @inline(never)
private func view440(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).layoutDirectionBehavior((node.int(1).map { value_LayoutDirectionBehavior($0, tokens) } ?? value_LayoutDirectionBehavior(0, tokens))))
}

@MainActor @inline(never)
private func view441(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).layoutPriority((node.double(1) ?? 0)))
}

@MainActor @inline(never)
private func view442(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).lineLimit((node.int(1) ?? 0), reservesSpace: (node.bool(2) ?? false)))
}

@MainActor @inline(never)
private func view443(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).lineLimit(node.int(1)))
}

@MainActor @inline(never)
private func view445(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).lineSpacing((node.cgFloat(1) ?? 0)))
}

@MainActor @inline(never)
private func view446(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).listItemTint(node.int(1).map { value_Color($0, tokens) }))
}

@MainActor @inline(never)
private func view447(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).listItemTint(node.int(1).map { value_ListItemTint($0, tokens) }))
}

@MainActor @inline(never)
private func view448(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).listRowSeparator((node.int(1).map { value_Visibility($0, tokens) } ?? value_Visibility(0, tokens)), edges: (node.int(2).map { value_VerticalEdge_Set($0, tokens) } ?? .all)))
}

@MainActor @inline(never)
private func view449(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).listRowSeparatorTint(node.int(1).map { value_Color($0, tokens) }, edges: (node.int(2).map { value_VerticalEdge_Set($0, tokens) } ?? .all)))
}

@MainActor @inline(never)
private func view450(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).listSectionSeparator((node.int(1).map { value_Visibility($0, tokens) } ?? value_Visibility(0, tokens)), edges: (node.int(2).map { value_VerticalEdge_Set($0, tokens) } ?? .all)))
}

@MainActor @inline(never)
private func view451(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).listSectionSeparatorTint(node.int(1).map { value_Color($0, tokens) }, edges: (node.int(2).map { value_VerticalEdge_Set($0, tokens) } ?? .all)))
}

@MainActor @inline(never)
private func view452(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).luminanceToAlpha())
}

@MainActor @inline(never)
private func view454(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).mask(alignment: (node.int(1).map { value_Alignment($0, tokens) } ?? .center), { ChildViews(nodes: node.views(2), tokens: tokens) }))
}

@MainActor @inline(never)
private func view455(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).menuActionDismissBehavior((node.int(1).map { value_MenuActionDismissBehavior($0, tokens) } ?? value_MenuActionDismissBehavior(0, tokens))))
}

@MainActor @inline(never)
private func view456(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).menuIndicator((node.int(1).map { value_Visibility($0, tokens) } ?? value_Visibility(0, tokens))))
}

@MainActor @inline(never)
private func view457(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).menuOrder((node.int(1).map { value_MenuOrder($0, tokens) } ?? value_MenuOrder(0, tokens))))
}

@MainActor @inline(never)
private func view458(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).minimumScaleFactor((node.cgFloat(1) ?? 0)))
}

@MainActor @inline(never)
private func view459(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).monospaced((node.bool(1) ?? true)))
}

@MainActor @inline(never)
private func view460(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).monospacedDigit())
}

@MainActor @inline(never)
private func view461(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).moveDisabled((node.bool(1) ?? false)))
}

@MainActor @inline(never)
private func view462(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).multilineTextAlignment((node.int(1).map { value_TextAlignment($0, tokens) } ?? value_TextAlignment(0, tokens))))
}

@MainActor @inline(never)
private func view463(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).navigationLinkIndicatorVisibility((node.int(1).map { value_Visibility($0, tokens) } ?? value_Visibility(0, tokens))))
}

@MainActor @inline(never)
private func view464(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).navigationSplitViewColumnWidth((node.cgFloat(1) ?? 0)))
}

@MainActor @inline(never)
private func view465(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).navigationSplitViewColumnWidth(min: node.cgFloat(1), ideal: (node.cgFloat(2) ?? 0), max: node.cgFloat(3)))
}

@MainActor @inline(never)
private func view467(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).offset(x: (node.cgFloat(1) ?? 0), y: (node.cgFloat(2) ?? 0)))
}

@MainActor @inline(never)
private func view468(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).onAppear())
}

@MainActor @inline(never)
private func view469(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).onDisappear())
}

@MainActor @inline(never)
private func view470(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).opacity((node.double(1) ?? 0)))
}

@MainActor @inline(never)
private func view472(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).overlay((node.int(1).map { value_AnyShapeStyleValue($0, tokens) } ?? value_AnyShapeStyleValue(0, tokens)), ignoresSafeAreaEdges: (node.int(2).map { value_Edge_Set($0, tokens) } ?? .all)))
}

@MainActor @inline(never)
private func view474(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).overlay(alignment: (node.int(1).map { value_Alignment($0, tokens) } ?? .center), content: { ChildViews(nodes: node.views(2), tokens: tokens) }))
}

@MainActor @inline(never)
private func view475(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).padding((node.cgFloat(1) ?? 0)))
}

@MainActor @inline(never)
private func view477(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).padding((node.int(1).map { value_Edge_Set($0, tokens) } ?? .all), node.cgFloat(2)))
}

@MainActor @inline(never)
private func view478(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).paletteSelectionEffect((node.int(1).map { value_PaletteSelectionEffect($0, tokens) } ?? value_PaletteSelectionEffect(0, tokens))))
}

@MainActor @inline(never)
private func view480(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).position(x: (node.cgFloat(1) ?? 0), y: (node.cgFloat(2) ?? 0)))
}

@MainActor @inline(never)
private func view481(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).privacySensitive((node.bool(1) ?? true)))
}

@MainActor @inline(never)
private func view482(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).redacted(reason: (node.int(1).map { value_RedactionReasons($0, tokens) } ?? value_RedactionReasons(0, tokens))))
}

@MainActor @inline(never)
private func view483(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).rotationEffect((node.int(1).map { value_Angle($0, tokens) } ?? value_Angle(0, tokens)), anchor: (node.int(2).map { value_UnitPoint($0, tokens) } ?? .center)))
}

@MainActor @inline(never)
private func view484(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).safeAreaInset(edge: (node.int(1).map { value_HorizontalEdge($0, tokens) } ?? value_HorizontalEdge(0, tokens)), alignment: (node.int(2).map { value_VerticalAlignment($0, tokens) } ?? .center), spacing: node.cgFloat(3), content: { ChildViews(nodes: node.views(4), tokens: tokens) }))
}

@MainActor @inline(never)
private func view485(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).safeAreaInset(edge: (node.int(1).map { value_VerticalEdge($0, tokens) } ?? value_VerticalEdge(0, tokens)), alignment: (node.int(2).map { value_HorizontalAlignment($0, tokens) } ?? .center), spacing: node.cgFloat(3), content: { ChildViews(nodes: node.views(4), tokens: tokens) }))
}

@MainActor @inline(never)
private func view486(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).safeAreaPadding((node.cgFloat(1) ?? 0)))
}

@MainActor @inline(never)
private func view488(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).safeAreaPadding((node.int(1).map { value_Edge_Set($0, tokens) } ?? .all), node.cgFloat(2)))
}

@MainActor @inline(never)
private func view489(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).saturation((node.double(1) ?? 0)))
}

@MainActor @inline(never)
private func view490(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).scaleEffect((node.cgFloat(1) ?? 0), anchor: (node.int(2).map { value_UnitPoint($0, tokens) } ?? .center)))
}

@MainActor @inline(never)
private func view492(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).scaleEffect(x: (node.cgFloat(1) ?? 1.0), y: (node.cgFloat(2) ?? 1.0), anchor: (node.int(3).map { value_UnitPoint($0, tokens) } ?? .center)))
}

@MainActor @inline(never)
private func view493(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).scaledToFill())
}

@MainActor @inline(never)
private func view494(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).scaledToFit())
}

@MainActor @inline(never)
private func view495(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).scenePadding((node.int(1).map { value_Edge_Set($0, tokens) } ?? .all)))
}

@MainActor @inline(never)
private func view496(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).scenePadding((node.int(1).map { value_ScenePadding($0, tokens) } ?? value_ScenePadding(0, tokens)), edges: (node.int(2).map { value_Edge_Set($0, tokens) } ?? .all)))
}

@MainActor @inline(never)
private func view497(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).scrollBounceBehavior((node.int(1).map { value_ScrollBounceBehavior($0, tokens) } ?? value_ScrollBounceBehavior(0, tokens)), axes: (node.int(2).map { value_Axis_Set($0, tokens) } ?? [.vertical])))
}

@MainActor @inline(never)
private func view498(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).scrollClipDisabled((node.bool(1) ?? true)))
}

@MainActor @inline(never)
private func view499(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).scrollContentBackground((node.int(1).map { value_Visibility($0, tokens) } ?? value_Visibility(0, tokens))))
}

@MainActor @inline(never)
private func view500(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).scrollDisabled((node.bool(1) ?? false)))
}

@MainActor @inline(never)
private func view501(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).scrollDismissesKeyboard((node.int(1).map { value_ScrollDismissesKeyboardMode($0, tokens) } ?? value_ScrollDismissesKeyboardMode(0, tokens))))
}

@MainActor @inline(never)
private func view502(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).scrollIndicators((node.int(1).map { value_ScrollIndicatorVisibility($0, tokens) } ?? value_ScrollIndicatorVisibility(0, tokens)), axes: (node.int(2).map { value_Axis_Set($0, tokens) } ?? [.vertical, .horizontal])))
}

@MainActor @inline(never)
private func view503(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).scrollIndicatorsFlash(onAppear: (node.bool(1) ?? false)))
}

@MainActor @inline(never)
private func view505(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).scrollTargetLayout(isEnabled: (node.bool(1) ?? true)))
}

@MainActor @inline(never)
private func view506(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).searchCompletion((node.string(1) ?? "")))
}

@MainActor @inline(never)
private func view508(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).selectionDisabled((node.bool(1) ?? true)))
}

@MainActor @inline(never)
private func view509(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).shadow(color: (node.int(1).map { value_Color($0, tokens) } ?? Color(.sRGBLinear, white: 0, opacity: 0.33)), radius: (node.cgFloat(2) ?? 0), x: (node.cgFloat(3) ?? 0), y: (node.cgFloat(4) ?? 0)))
}

@MainActor @inline(never)
private func view510(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).speechAdjustedPitch((node.double(1) ?? 0)))
}

@MainActor @inline(never)
private func view511(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).speechAlwaysIncludesPunctuation((node.bool(1) ?? true)))
}

@MainActor @inline(never)
private func view512(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).speechAnnouncementsQueued((node.bool(1) ?? true)))
}

@MainActor @inline(never)
private func view513(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).speechSpellsOutCharacters((node.bool(1) ?? true)))
}

@MainActor @inline(never)
private func view514(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).springLoadingBehavior((node.int(1).map { value_SpringLoadingBehavior($0, tokens) } ?? value_SpringLoadingBehavior(0, tokens))))
}

@MainActor @inline(never)
private func view515(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).strikethrough((node.bool(1) ?? true), pattern: (node.int(2).map { value_Text_LineStyle_Pattern($0, tokens) } ?? .solid), color: node.int(3).map { value_Color($0, tokens) }))
}

@MainActor @inline(never)
private func view516(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).submitLabel((node.int(1).map { value_SubmitLabel($0, tokens) } ?? value_SubmitLabel(0, tokens))))
}

@MainActor @inline(never)
private func view517(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).submitScope((node.bool(1) ?? true)))
}

@MainActor @inline(never)
private func view518(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).swipeActions(edge: (node.int(1).map { value_HorizontalEdge($0, tokens) } ?? .trailing), allowsFullSwipe: (node.bool(2) ?? true), content: { ChildViews(nodes: node.views(3), tokens: tokens) }))
}

@MainActor @inline(never)
private func view519(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).symbolEffectsRemoved((node.bool(1) ?? true)))
}

@MainActor @inline(never)
private func view520(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).symbolRenderingMode(node.int(1).map { value_SymbolRenderingMode($0, tokens) }))
}

@MainActor @inline(never)
private func view521(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).symbolVariant((node.int(1).map { value_SymbolVariants($0, tokens) } ?? value_SymbolVariants(0, tokens))))
}

@MainActor @inline(never)
private func view522(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).tabItem({ ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view523(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).tableColumnHeaders((node.int(1).map { value_Visibility($0, tokens) } ?? value_Visibility(0, tokens))))
}

@MainActor @inline(never)
private func view524(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).textCase(node.int(1).map { value_Text_Case($0, tokens) }))
}

@MainActor @inline(never)
private func view525(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).textScale((node.int(1).map { value_Text_Scale($0, tokens) } ?? value_Text_Scale(0, tokens)), isEnabled: (node.bool(2) ?? true)))
}

@MainActor @inline(never)
private func view526(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).tint(node.int(1).map { value_ColorStyleValue($0, tokens) }))
}

@MainActor @inline(never)
private func view527(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).tint(node.int(1).map { value_Color($0, tokens) }))
}

@MainActor @inline(never)
private func view528(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).tracking((node.cgFloat(1) ?? 0)))
}

@MainActor @inline(never)
private func view530(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).transition((node.int(1).map { value_AnyTransition($0, tokens) } ?? value_AnyTransition(0, tokens))))
}

@MainActor @inline(never)
private func view531(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).truncationMode((node.int(1).map { value_Text_TruncationMode($0, tokens) } ?? value_Text_TruncationMode(0, tokens))))
}

@MainActor @inline(never)
private func view532(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).typeSelectEquivalent((node.key(1) ?? LocalizedStringKey(""))))
}

@MainActor @inline(never)
private func view533(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).typeSelectEquivalent((node.string(1) ?? "")))
}

@MainActor @inline(never)
private func view537(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).typesettingLanguage((node.int(1).map { value_TypesettingLanguage($0, tokens) } ?? value_TypesettingLanguage(0, tokens)), isEnabled: (node.bool(2) ?? true)))
}

@MainActor @inline(never)
private func view538(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).underline((node.bool(1) ?? true), pattern: (node.int(2).map { value_Text_LineStyle_Pattern($0, tokens) } ?? .solid), color: node.int(3).map { value_Color($0, tokens) }))
}

@MainActor @inline(never)
private func view539(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).unredacted())
}

@MainActor @inline(never)
private func view540(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).zIndex((node.double(1) ?? 0)))
}

@MainActor @inline(never)
private func view541(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(ViewThatFits(in: (node.int(0).map { value_Axis_Set($0, tokens) } ?? [.horizontal, .vertical]), content: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view542(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(ZStack(alignment: (node.int(0).map { value_Alignment($0, tokens) } ?? .center), content: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

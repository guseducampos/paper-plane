import Charts
import EngineVM
import Foundation
import SwiftUI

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
    case 1: return Chart3DPose.back
    case 2: return Chart3DPose.bottom
    case 3: return Chart3DPose.front
    case 4: return Chart3DPose.left
    case 5: return Chart3DPose.right
    case 6: return Chart3DPose.top
    default: return Chart3DPose.`default`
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
func value_DragDropPreviewsFormation(_ id: Int, _ tokens: RenderContext) -> DragDropPreviewsFormation {
    switch id {
    case 1: return DragDropPreviewsFormation.list
    case 2: return DragDropPreviewsFormation.none
    case 3: return DragDropPreviewsFormation.pile
    case 4: return DragDropPreviewsFormation.stack
    default: return DragDropPreviewsFormation.`default`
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
    case 1: return tokens.font("body") ?? Font.body
    case 2: return tokens.font("callout") ?? Font.callout
    case 3: return tokens.font("caption") ?? Font.caption
    case 4: return tokens.font("caption2") ?? Font.caption2
    case 5: return tokens.font("footnote") ?? Font.footnote
    case 6: return tokens.font("headline") ?? Font.headline
    case 7: return tokens.font("largeTitle") ?? Font.largeTitle
    case 8: return tokens.font("subheadline") ?? Font.subheadline
    case 9: return tokens.font("title") ?? Font.title
    case 10: return tokens.font("title2") ?? Font.title2
    case 11: return tokens.font("title3") ?? Font.title3
    default: return tokens.font("default") ?? Font.`default`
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
    case 2: return MaterialActiveAppearance.inactive
    case 3: return MaterialActiveAppearance.matchWindow
    default: return MaterialActiveAppearance.active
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
    case 1: return Text.WritingDirectionStrategy.contentBased
    case 2: return Text.WritingDirectionStrategy.layoutBased
    default: return Text.WritingDirectionStrategy.`default`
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

@available(macOS 27.0, iOS 27.0, *)
@MainActor
func value_TextInputBorderShape(_ id: Int, _ tokens: RenderContext) -> TextInputBorderShape {
    switch id {
    case 1: return TextInputBorderShape.capsule
    case 2: return TextInputBorderShape.roundedRectangle
    default: return TextInputBorderShape.automatic
    }
}

@MainActor
func value_TextInputFormattingControlPlacement_Set(_ id: Int, _ tokens: RenderContext) -> TextInputFormattingControlPlacement.Set {
    switch id {
    case 1: return TextInputFormattingControlPlacement.Set.accessoryBar
    case 2: return TextInputFormattingControlPlacement.Set.all
    case 3: return TextInputFormattingControlPlacement.Set.contextMenu
    case 4: return TextInputFormattingControlPlacement.Set.fontPanel
    default: return TextInputFormattingControlPlacement.Set.`default`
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
    default: return nil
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
func valueArgument_ButtonSizing(_ argument: ViewArgument?, _ tokens: RenderContext) -> ButtonSizing? {
    switch argument {
    case .int(let id)?: return value_ButtonSizing(id, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_Chart3DCameraProjection(_ argument: ViewArgument?, _ tokens: RenderContext) -> Chart3DCameraProjection? {
    switch argument {
    case .int(let id)?: return value_Chart3DCameraProjection(id, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_Chart3DPose(_ argument: ViewArgument?, _ tokens: RenderContext) -> Chart3DPose? {
    switch argument {
    case .int(let id)?: return value_Chart3DPose(id, tokens)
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

@available(macOS 27.1, iOS 27.1, *)
@MainActor
func valueArgument_ContentMarginGuide(_ argument: ViewArgument?, _ tokens: RenderContext) -> ContentMarginGuide? {
    switch argument {
    case .int(let id)?: return value_ContentMarginGuide(id, tokens)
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
func valueArgument_DragDropPreviewsFormation(_ argument: ViewArgument?, _ tokens: RenderContext) -> DragDropPreviewsFormation? {
    switch argument {
    case .int(let id)?: return value_DragDropPreviewsFormation(id, tokens)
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
func valueArgument_Edge_Corner_Style(_ argument: ViewArgument?, _ tokens: RenderContext) -> Edge.Corner.Style? {
    switch argument {
    case .int(let id)?: return value_Edge_Corner_Style(id, tokens)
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
func valueArgument_EventModifiers(_ argument: ViewArgument?, _ tokens: RenderContext) -> EventModifiers? {
    switch argument {
    case .int(let id)?: return value_EventModifiers(id, tokens)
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
func valueArgument_Glass(_ argument: ViewArgument?, _ tokens: RenderContext) -> Glass? {
    switch argument {
    case .int(let id)?: return value_Glass(id, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_GlassEffectTransition(_ argument: ViewArgument?, _ tokens: RenderContext) -> GlassEffectTransition? {
    switch argument {
    case .int(let id)?: return value_GlassEffectTransition(id, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_Gradient_ColorSpace(_ argument: ViewArgument?, _ tokens: RenderContext) -> Gradient.ColorSpace? {
    switch argument {
    case .int(let id)?: return value_Gradient_ColorSpace(id, tokens)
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
func valueArgument_Image_Interpolation(_ argument: ViewArgument?, _ tokens: RenderContext) -> Image.Interpolation? {
    switch argument {
    case .int(let id)?: return value_Image_Interpolation(id, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_Image_ResizingMode(_ argument: ViewArgument?, _ tokens: RenderContext) -> Image.ResizingMode? {
    switch argument {
    case .int(let id)?: return value_Image_ResizingMode(id, tokens)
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
func valueArgument_Image_TemplateRenderingMode(_ argument: ViewArgument?, _ tokens: RenderContext) -> Image.TemplateRenderingMode? {
    switch argument {
    case .int(let id)?: return value_Image_TemplateRenderingMode(id, tokens)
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
func valueArgument_MaterialActiveAppearance(_ argument: ViewArgument?, _ tokens: RenderContext) -> MaterialActiveAppearance? {
    switch argument {
    case .int(let id)?: return value_MaterialActiveAppearance(id, tokens)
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
func valueArgument_PointerStyle(_ argument: ViewArgument?, _ tokens: RenderContext) -> PointerStyle? {
    switch argument {
    case .int(let id)?: return value_PointerStyle(id, tokens)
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
func valueArgument_ScrollAnchorRole(_ argument: ViewArgument?, _ tokens: RenderContext) -> ScrollAnchorRole? {
    switch argument {
    case .int(let id)?: return value_ScrollAnchorRole(id, tokens)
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
func valueArgument_ScrollEdgeEffectStyle(_ argument: ViewArgument?, _ tokens: RenderContext) -> ScrollEdgeEffectStyle? {
    switch argument {
    case .int(let id)?: return value_ScrollEdgeEffectStyle(id, tokens)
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
func valueArgument_SymbolColorRenderingMode(_ argument: ViewArgument?, _ tokens: RenderContext) -> SymbolColorRenderingMode? {
    switch argument {
    case .int(let id)?: return value_SymbolColorRenderingMode(id, tokens)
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
func valueArgument_SymbolVariableValueMode(_ argument: ViewArgument?, _ tokens: RenderContext) -> SymbolVariableValueMode? {
    switch argument {
    case .int(let id)?: return value_SymbolVariableValueMode(id, tokens)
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
func valueArgument_Text_AlignmentStrategy(_ argument: ViewArgument?, _ tokens: RenderContext) -> Text.AlignmentStrategy? {
    switch argument {
    case .int(let id)?: return value_Text_AlignmentStrategy(id, tokens)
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
func valueArgument_Text_WritingDirectionStrategy(_ argument: ViewArgument?, _ tokens: RenderContext) -> Text.WritingDirectionStrategy? {
    switch argument {
    case .int(let id)?: return value_Text_WritingDirectionStrategy(id, tokens)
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

@available(macOS 27.0, iOS 27.0, *)
@MainActor
func valueArgument_TextInputBorderShape(_ argument: ViewArgument?, _ tokens: RenderContext) -> TextInputBorderShape? {
    switch argument {
    case .int(let id)?: return value_TextInputBorderShape(id, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_TextInputFormattingControlPlacement_Set(_ argument: ViewArgument?, _ tokens: RenderContext) -> TextInputFormattingControlPlacement.Set? {
    switch argument {
    case .int(let id)?: return value_TextInputFormattingControlPlacement_Set(id, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_TextSelectionAffinity(_ argument: ViewArgument?, _ tokens: RenderContext) -> TextSelectionAffinity? {
    switch argument {
    case .int(let id)?: return value_TextSelectionAffinity(id, tokens)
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
func valueArgument_WritingToolsBehavior(_ argument: ViewArgument?, _ tokens: RenderContext) -> WritingToolsBehavior? {
    switch argument {
    case .int(let id)?: return value_WritingToolsBehavior(id, tokens)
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
    case 93: return value93(node, tokens)
    case 94: return value94(node, tokens)
    case 95: return value95(node, tokens)
    case 97: return value97(node, tokens)
    case 98: return value98(node, tokens)
    case 99: return value99(node, tokens)
    case 101: return value101(node, tokens)
    case 103: return value103(node, tokens)
    case 104: return value104(node, tokens)
    default: return nil
    }
}

@MainActor
func valueNode_Font(_ node: ViewNode, _ tokens: RenderContext) -> Font? {
    if let id = node.staticValue { return value_Font(id, tokens) }
    switch node.api {
    case 149: return value149(node, tokens)
    case 150: return value150(node, tokens)
    case 151: return value151(node, tokens)
    case 152: return value152(node, tokens)
    case 153: return value153(node, tokens)
    case 154: return value154(node, tokens)
    case 155: return value155(node, tokens)
    case 156: return value156(node, tokens)
    case 157: return value157(node, tokens)
    case 158: return value158(node, tokens)
    case 159: return value159(node, tokens)
    case 160: return value160(node, tokens)
    case 161: return value161(node, tokens)
    case 162: return value162(node, tokens)
    case 163: return value163(node, tokens)
    case 164: return value164(node, tokens)
    case 165: return value165(node, tokens)
    case 166: return value166(node, tokens)
    case 167: return value167(node, tokens)
    case 168: return value168(node, tokens)
    case 169: return value169(node, tokens)
    case 170: return value170(node, tokens)
    case 171: return value171(node, tokens)
    case 172: return value172(node, tokens)
    case 173: return value173(node, tokens)
    default: return nil
    }
}

@MainActor
func renderText(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    switch node.api {
    case 427: return text427(node, tokens)
    case 428: return text428(node, tokens)
    case 429: return text429(node, tokens)
    case 430: return text430(node, tokens)
    case 432: return text432(node, tokens)
    case 433: return text433(node, tokens)
    case 434: return text434(node, tokens)
    case 435: return text435(node, tokens)
    case 436: return text436(node, tokens)
    case 437: return text437(node, tokens)
    case 438: return text438(node, tokens)
    case 439: return text439(node, tokens)
    case 440: return text440(node, tokens)
    case 441: return text441(node, tokens)
    case 442: return text442(node, tokens)
    case 443: return text443(node, tokens)
    case 444: return text444(node, tokens)
    case 451: return text451(node, tokens)
    case 452: return text452(node, tokens)
    case 453: return text453(node, tokens)
    case 454: return text454(node, tokens)
    case 455: return text455(node, tokens)
    case 456: return text456(node, tokens)
    case 457: return text457(node, tokens)
    case 458: return text458(node, tokens)
    case 459: return text459(node, tokens)
    case 460: return text460(node, tokens)
    case 461: return text461(node, tokens)
    case 462: return text462(node, tokens)
    case 463: return text463(node, tokens)
    case 464: return text464(node, tokens)
    case 466: return text466(node, tokens)
    case 467: return text467(node, tokens)
    case 468: return text468(node, tokens)
    default: return Text(verbatim: "")
    }
}

@MainActor
func renderImage(_ node: ViewNode, _ tokens: RenderContext) -> Image {
    switch node.api {
    case 195: return image195(node, tokens)
    case 196: return image196(node, tokens)
    case 197: return image197(node, tokens)
    case 199: return image199(node, tokens)
    case 205: return image205(node, tokens)
    case 206: return image206(node, tokens)
    case 210: return image210(node, tokens)
    case 211: return image211(node, tokens)
    case 212: return image212(node, tokens)
    case 213: return image213(node, tokens)
    case 214: return image214(node, tokens)
    case 215: return image215(node, tokens)
    case 216: return image216(node, tokens)
    case 217: return image217(node, tokens)
    default: return Image(size: CGSize(width: 0, height: 0)) { _ in }
    }
}

@MainActor
func renderView(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    switch node.api {
    case 195: return AnyView(image195(node, tokens))
    case 196: return AnyView(image196(node, tokens))
    case 197: return AnyView(image197(node, tokens))
    case 199: return AnyView(image199(node, tokens))
    case 205: return AnyView(image205(node, tokens))
    case 206: return AnyView(image206(node, tokens))
    case 210: return AnyView(image210(node, tokens))
    case 211: return AnyView(image211(node, tokens))
    case 212: return AnyView(image212(node, tokens))
    case 213: return AnyView(image213(node, tokens))
    case 214: return AnyView(image214(node, tokens))
    case 215: return AnyView(image215(node, tokens))
    case 216: return AnyView(image216(node, tokens))
    case 217: return AnyView(image217(node, tokens))
    case 5: return view5(node, tokens)
    case 13: if #available(macOS 27.1, iOS 27.1, *) { return view13(node, tokens) } else { return AnyView(EmptyView()) }
    case 21: return tokens.control(view21(node, tokens), node)
    case 24: return tokens.control(view24(node, tokens), node)
    case 27: return tokens.control(view27(node, tokens), node)
    case 30: return tokens.control(view30(node, tokens), node)
    case 33: return tokens.control(view33(node, tokens), node)
    case 36: return tokens.control(view36(node, tokens), node)
    case 40: return tokens.control(view40(node, tokens), node)
    case 42: return tokens.control(view42(node, tokens), node)
    case 43: return view43(node, tokens)
    case 44: return view44(node, tokens)
    case 45: return view45(node, tokens)
    case 46: return view46(node, tokens)
    case 49: return tokens.chart(view49(node, tokens))
    case 91: return view91(node, tokens)
    case 92: return view92(node, tokens)
    case 95: return view95(node, tokens)
    case 97: return view97(node, tokens)
    case 98: return view98(node, tokens)
    case 99: return view99(node, tokens)
    case 101: return view101(node, tokens)
    case 105: return view105(node, tokens)
    case 106: return view106(node, tokens)
    case 107: return view107(node, tokens)
    case 108: return view108(node, tokens)
    case 109: return view109(node, tokens)
    case 110: return view110(node, tokens)
    case 111: return view111(node, tokens)
    case 112: return view112(node, tokens)
    case 113: return view113(node, tokens)
    case 114: return view114(node, tokens)
    case 115: return view115(node, tokens)
    case 116: return view116(node, tokens)
    case 117: return view117(node, tokens)
    case 118: return view118(node, tokens)
    case 119: return view119(node, tokens)
    case 120: return view120(node, tokens)
    case 121: return view121(node, tokens)
    case 122: return view122(node, tokens)
    case 123: return view123(node, tokens)
    case 124: return view124(node, tokens)
    case 126: return view126(node, tokens)
    case 127: return view127(node, tokens)
    case 129: return view129(node, tokens)
    case 130: return view130(node, tokens)
    case 132: return view132(node, tokens)
    case 134: return view134(node, tokens)
    case 135: return view135(node, tokens)
    case 136: return view136(node, tokens)
    case 137: return view137(node, tokens)
    case 139: return view139(node, tokens)
    case 141: return view141(node, tokens)
    case 143: return view143(node, tokens)
    case 145: return view145(node, tokens)
    case 146: return view146(node, tokens)
    case 147: return view147(node, tokens)
    case 148: return view148(node, tokens)
    case 175: return view175(node, tokens)
    case 176: return view176(node, tokens)
    case 177: return view177(node, tokens)
    case 178: return view178(node, tokens)
    case 179: return view179(node, tokens)
    case 180: return view180(node, tokens)
    case 181: return view181(node, tokens)
    case 182: return view182(node, tokens)
    case 183: return view183(node, tokens)
    case 184: return view184(node, tokens)
    case 187: return view187(node, tokens)
    case 188: return view188(node, tokens)
    case 189: return view189(node, tokens)
    case 191: return view191(node, tokens)
    case 192: return view192(node, tokens)
    case 194: return view194(node, tokens)
    case 218: return view218(node, tokens)
    case 220: return view220(node, tokens)
    case 222: return view222(node, tokens)
    case 224: return view224(node, tokens)
    case 226: return view226(node, tokens)
    case 227: return view227(node, tokens)
    case 229: return view229(node, tokens)
    case 230: return view230(node, tokens)
    case 232: return view232(node, tokens)
    case 234: return view234(node, tokens)
    case 235: return view235(node, tokens)
    case 236: return view236(node, tokens)
    case 238: return view238(node, tokens)
    case 239: return view239(node, tokens)
    case 241: return view241(node, tokens)
    case 242: return view242(node, tokens)
    case 245: return view245(node, tokens)
    case 246: return view246(node, tokens)
    case 247: return view247(node, tokens)
    case 279: return view279(node, tokens)
    case 282: return view282(node, tokens)
    case 288: return view288(node, tokens)
    case 294: return view294(node, tokens)
    case 299: return view299(node, tokens)
    case 301: return view301(node, tokens)
    case 302: return view302(node, tokens)
    case 305: return view305(node, tokens)
    case 307: return view307(node, tokens)
    case 310: return view310(node, tokens)
    case 313: return view313(node, tokens)
    case 316: return view316(node, tokens)
    case 317: return view317(node, tokens)
    case 327: return view327(node, tokens)
    case 328: return view328(node, tokens)
    case 329: return view329(node, tokens)
    case 330: return view330(node, tokens)
    case 331: return view331(node, tokens)
    case 332: return view332(node, tokens)
    case 333: return view333(node, tokens)
    case 335: return view335(node, tokens)
    case 339: return view339(node, tokens)
    case 340: return view340(node, tokens)
    case 341: return view341(node, tokens)
    case 342: return view342(node, tokens)
    case 343: return view343(node, tokens)
    case 354: return view354(node, tokens)
    case 356: return view356(node, tokens)
    case 365: return view365(node, tokens)
    case 366: return view366(node, tokens)
    case 367: return view367(node, tokens)
    case 369: return view369(node, tokens)
    case 371: return view371(node, tokens)
    case 373: return view373(node, tokens)
    case 374: return view374(node, tokens)
    case 375: return view375(node, tokens)
    case 376: return view376(node, tokens)
    case 381: return view381(node, tokens)
    case 382: return view382(node, tokens)
    case 383: return view383(node, tokens)
    case 384: return view384(node, tokens)
    case 385: return view385(node, tokens)
    case 388: return tokens.control(view388(node, tokens), node)
    case 389: return tokens.control(view389(node, tokens), node)
    case 390: return tokens.control(view390(node, tokens), node)
    case 391: return tokens.control(view391(node, tokens), node)
    case 393: return view393(node, tokens)
    case 395: return tokens.control(view395(node, tokens), node)
    case 396: return tokens.control(view396(node, tokens), node)
    case 397: return tokens.control(view397(node, tokens), node)
    case 398: return tokens.control(view398(node, tokens), node)
    case 402: return tokens.control(view402(node, tokens), node)
    case 403: return tokens.control(view403(node, tokens), node)
    case 404: return tokens.control(view404(node, tokens), node)
    case 405: return tokens.control(view405(node, tokens), node)
    case 409: return tokens.control(view409(node, tokens), node)
    case 410: return tokens.control(view410(node, tokens), node)
    case 411: return tokens.control(view411(node, tokens), node)
    case 412: return tokens.control(view412(node, tokens), node)
    case 417: return tokens.control(view417(node, tokens), node)
    case 418: return tokens.control(view418(node, tokens), node)
    case 419: return tokens.control(view419(node, tokens), node)
    case 420: return tokens.control(view420(node, tokens), node)
    case 421: return tokens.control(view421(node, tokens), node)
    case 422: return tokens.control(view422(node, tokens), node)
    case 423: return tokens.control(view423(node, tokens), node)
    case 424: return tokens.control(view424(node, tokens), node)
    case 469: return tokens.control(view469(node, tokens), node)
    case 470: return tokens.control(view470(node, tokens), node)
    case 483: return tokens.control(view483(node, tokens), node)
    case 484: return tokens.control(view484(node, tokens), node)
    case 491: return tokens.control(view491(node, tokens), node)
    case 492: return tokens.control(view492(node, tokens), node)
    case 505: return tokens.control(view505(node, tokens), node)
    case 506: return tokens.control(view506(node, tokens), node)
    case 510: if #available(macOS 27.0, iOS 27.0, *) { return view510(node, tokens) } else { return AnyView(EmptyView()) }
    case 513: return tokens.control(view513(node, tokens), node)
    case 519: return tokens.control(view519(node, tokens), node)
    case 525: return tokens.control(view525(node, tokens), node)
    case 530: return tokens.control(view530(node, tokens), node)
    case 533: return view533(node, tokens)
    case 535: return view535(node, tokens)
    case 536: return view536(node, tokens)
    case 537: return view537(node, tokens)
    case 538: return view538(node, tokens)
    case 539: return view539(node, tokens)
    case 540: return view540(node, tokens)
    case 541: return view541(node, tokens)
    case 542: return view542(node, tokens)
    case 543: return view543(node, tokens)
    case 544: return view544(node, tokens)
    case 545: return view545(node, tokens)
    case 546: return view546(node, tokens)
    case 547: return view547(node, tokens)
    case 548: return view548(node, tokens)
    case 549: return view549(node, tokens)
    case 550: return view550(node, tokens)
    case 553: return view553(node, tokens)
    case 556: return view556(node, tokens)
    case 557: return view557(node, tokens)
    case 558: return view558(node, tokens)
    case 559: return view559(node, tokens)
    case 560: return view560(node, tokens)
    case 561: return view561(node, tokens)
    case 562: return view562(node, tokens)
    case 563: return view563(node, tokens)
    case 564: return view564(node, tokens)
    case 565: return view565(node, tokens)
    case 566: return view566(node, tokens)
    case 567: return view567(node, tokens)
    case 568: return view568(node, tokens)
    case 569: return view569(node, tokens)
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
    case 587: return view587(node, tokens)
    case 588: return view588(node, tokens)
    case 589: return view589(node, tokens)
    case 590: return view590(node, tokens)
    case 591: return view591(node, tokens)
    case 592: return view592(node, tokens)
    case 594: return view594(node, tokens)
    case 595: return view595(node, tokens)
    case 596: return view596(node, tokens)
    case 597: return view597(node, tokens)
    case 598: return view598(node, tokens)
    case 600: return view600(node, tokens)
    case 601: return view601(node, tokens)
    case 602: return view602(node, tokens)
    case 603: return view603(node, tokens)
    case 604: return view604(node, tokens)
    case 606: return view606(node, tokens)
    case 607: return view607(node, tokens)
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
    case 620: if #available(macOS 27.1, iOS 27.1, *) { return view620(node, tokens) } else { return AnyView(EmptyView()) }
    case 621: return view621(node, tokens)
    case 622: return view622(node, tokens)
    case 623: return view623(node, tokens)
    case 626: return view626(node, tokens)
    case 627: return view627(node, tokens)
    case 628: return view628(node, tokens)
    case 629: return view629(node, tokens)
    case 631: return view631(node, tokens)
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
    case 645: return view645(node, tokens)
    case 646: return view646(node, tokens)
    case 647: return view647(node, tokens)
    case 648: return view648(node, tokens)
    case 649: return view649(node, tokens)
    case 650: return view650(node, tokens)
    case 652: return view652(node, tokens)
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
    case 684: return view684(node, tokens)
    case 685: return view685(node, tokens)
    case 686: return view686(node, tokens)
    case 687: return view687(node, tokens)
    case 688: return view688(node, tokens)
    case 689: return view689(node, tokens)
    case 690: return view690(node, tokens)
    case 691: return view691(node, tokens)
    case 692: return view692(node, tokens)
    case 693: return view693(node, tokens)
    case 695: return view695(node, tokens)
    case 696: return view696(node, tokens)
    case 697: return view697(node, tokens)
    case 698: return view698(node, tokens)
    case 699: if #available(macOS 27.0, iOS 27.0, *) { return view699(node, tokens) } else { return AnyView(EmptyView()) }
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
    case 721: return view721(node, tokens)
    case 722: return view722(node, tokens)
    case 723: return view723(node, tokens)
    case 724: return view724(node, tokens)
    case 725: return view725(node, tokens)
    case 726: return view726(node, tokens)
    case 727: return view727(node, tokens)
    case 728: return view728(node, tokens)
    case 729: return view729(node, tokens)
    case 730: return view730(node, tokens)
    case 731: return view731(node, tokens)
    case 732: return view732(node, tokens)
    case 733: return view733(node, tokens)
    case 734: return view734(node, tokens)
    case 735: return view735(node, tokens)
    case 736: return view736(node, tokens)
    case 737: return view737(node, tokens)
    case 738: return view738(node, tokens)
    case 739: return view739(node, tokens)
    case 740: return view740(node, tokens)
    case 741: return view741(node, tokens)
    case 742: return view742(node, tokens)
    case 743: return view743(node, tokens)
    case 744: return view744(node, tokens)
    case 745: return view745(node, tokens)
    case 746: return view746(node, tokens)
    case 748: return view748(node, tokens)
    case 749: return view749(node, tokens)
    case 750: return view750(node, tokens)
    case 751: return view751(node, tokens)
    case 752: return view752(node, tokens)
    case 753: return view753(node, tokens)
    case 754: return view754(node, tokens)
    case 755: return view755(node, tokens)
    case 756: if #available(macOS 27.1, iOS 27.1, *) { return view756(node, tokens) } else { return AnyView(EmptyView()) }
    case 757: if #available(macOS 27.1, iOS 27.1, *) { return view757(node, tokens) } else { return AnyView(EmptyView()) }
    case 758: return view758(node, tokens)
    case 760: return view760(node, tokens)
    case 761: return view761(node, tokens)
    case 762: return view762(node, tokens)
    case 763: return view763(node, tokens)
    case 765: return view765(node, tokens)
    case 766: return view766(node, tokens)
    case 767: return view767(node, tokens)
    case 768: return view768(node, tokens)
    case 769: return view769(node, tokens)
    case 770: return view770(node, tokens)
    case 771: return view771(node, tokens)
    case 772: return view772(node, tokens)
    case 773: return view773(node, tokens)
    case 775: return view775(node, tokens)
    case 776: return view776(node, tokens)
    case 777: return view777(node, tokens)
    case 779: return view779(node, tokens)
    case 780: return view780(node, tokens)
    case 781: return view781(node, tokens)
    case 782: return view782(node, tokens)
    case 783: return view783(node, tokens)
    case 784: return view784(node, tokens)
    case 785: return view785(node, tokens)
    case 786: return view786(node, tokens)
    case 787: return view787(node, tokens)
    case 788: return view788(node, tokens)
    case 789: return view789(node, tokens)
    case 790: return view790(node, tokens)
    case 791: return view791(node, tokens)
    case 792: return view792(node, tokens)
    case 794: return view794(node, tokens)
    case 795: return view795(node, tokens)
    case 797: return view797(node, tokens)
    case 798: return view798(node, tokens)
    case 800: return view800(node, tokens)
    case 801: return view801(node, tokens)
    case 802: return view802(node, tokens)
    case 803: return view803(node, tokens)
    case 804: return view804(node, tokens)
    case 805: return view805(node, tokens)
    case 806: return view806(node, tokens)
    case 807: if #available(macOS 27.1, iOS 27.1, *) { return view807(node, tokens) } else { return AnyView(EmptyView()) }
    case 808: if #available(macOS 27.1, iOS 27.1, *) { return view808(node, tokens) } else { return AnyView(EmptyView()) }
    case 809: if #available(macOS 27.1, iOS 27.1, *) { return view809(node, tokens) } else { return AnyView(EmptyView()) }
    case 810: if #available(macOS 27.1, iOS 27.1, *) { return view810(node, tokens) } else { return AnyView(EmptyView()) }
    case 811: return view811(node, tokens)
    case 812: return view812(node, tokens)
    case 813: return view813(node, tokens)
    case 814: return view814(node, tokens)
    case 816: return view816(node, tokens)
    case 817: if #available(macOS 27.0, iOS 27.0, *) { return view817(node, tokens) } else { return AnyView(EmptyView()) }
    case 818: return view818(node, tokens)
    case 819: return view819(node, tokens)
    case 820: return view820(node, tokens)
    case 821: return view821(node, tokens)
    case 822: return view822(node, tokens)
    case 823: return view823(node, tokens)
    case 824: return view824(node, tokens)
    case 825: return view825(node, tokens)
    case 826: return view826(node, tokens)
    case 827: return view827(node, tokens)
    case 828: return view828(node, tokens)
    case 829: if #available(macOS 27.0, iOS 27.0, *) { return view829(node, tokens) } else { return AnyView(EmptyView()) }
    case 830: return view830(node, tokens)
    case 831: return view831(node, tokens)
    case 834: return view834(node, tokens)
    case 835: return view835(node, tokens)
    case 836: return view836(node, tokens)
    case 837: return view837(node, tokens)
    case 838: return view838(node, tokens)
    case 839: return view839(node, tokens)
    case 840: return view840(node, tokens)
    case 842: return view842(node, tokens)
    case 843: return view843(node, tokens)
    case 844: return view844(node, tokens)
    case 845: return view845(node, tokens)
    case 846: return view846(node, tokens)
    case 849: return view849(node, tokens)
    case 850: return view850(node, tokens)
    case 851: return view851(node, tokens)
    case 852: return view852(node, tokens)
    case 853: return view853(node, tokens)
    case 854: return view854(node, tokens)
    case 855: return view855(node, tokens)
    case 856: return view856(node, tokens)
    case 857: return view857(node, tokens)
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
    case 14: return chart14(node, tokens)
    case 15: return chart15(node, tokens)
    case 16: return chart16(node, tokens)
    case 17: return chart17(node, tokens)
    case 18: return chart18(node, tokens)
    case 19: return chart19(node, tokens)
    case 20: return chart20(node, tokens)
    case 50: return chart50(node, tokens)
    case 51: return chart51(node, tokens)
    case 52: return chart52(node, tokens)
    case 53: return chart53(node, tokens)
    case 54: return chart54(node, tokens)
    case 56: return chart56(node, tokens)
    case 57: return chart57(node, tokens)
    case 58: return chart58(node, tokens)
    case 60: return chart60(node, tokens)
    case 62: return chart62(node, tokens)
    case 64: return chart64(node, tokens)
    case 65: return chart65(node, tokens)
    case 66: return chart66(node, tokens)
    case 67: return chart67(node, tokens)
    case 69: return chart69(node, tokens)
    case 70: return chart70(node, tokens)
    case 71: return chart71(node, tokens)
    case 72: return chart72(node, tokens)
    case 74: return chart74(node, tokens)
    case 75: return chart75(node, tokens)
    case 77: return chart77(node, tokens)
    case 78: return chart78(node, tokens)
    case 79: return chart79(node, tokens)
    case 80: return chart80(node, tokens)
    case 81: return chart81(node, tokens)
    case 82: return chart82(node, tokens)
    case 83: return chart83(node, tokens)
    case 85: return chart85(node, tokens)
    case 86: return chart86(node, tokens)
    case 87: return chart87(node, tokens)
    case 89: return chart89(node, tokens)
    case 90: return chart90(node, tokens)
    case 248: return chart248(node, tokens)
    case 249: return chart249(node, tokens)
    case 323: return chart323(node, tokens)
    case 324: return chart324(node, tokens)
    case 325: return chart325(node, tokens)
    case 344: return chart344(node, tokens)
    case 345: return chart345(node, tokens)
    case 346: return chart346(node, tokens)
    case 348: return chart348(node, tokens)
    case 349: return chart349(node, tokens)
    case 350: return chart350(node, tokens)
    case 351: return chart351(node, tokens)
    case 352: return chart352(node, tokens)
    case 353: return chart353(node, tokens)
    case 358: return chart358(node, tokens)
    case 359: return chart359(node, tokens)
    case 360: return chart360(node, tokens)
    case 362: return chart362(node, tokens)
    case 363: return chart363(node, tokens)
    case 364: return chart364(node, tokens)
    default: return specialChartContent(node, tokens)
    }
}

@MainActor
func shapeArgument(_ node: ViewNode, _ tokens: RenderContext) -> AnyShape {
    switch node.api {
    case 5: return AnyShape(shape5(node, tokens))
    case 43: return AnyShape(shape43(node, tokens))
    case 44: return AnyShape(shape44(node, tokens))
    case 45: return AnyShape(shape45(node, tokens))
    case 46: return AnyShape(shape46(node, tokens))
    case 91: return AnyShape(shape91(node, tokens))
    case 92: return AnyShape(shape92(node, tokens))
    case 105: return AnyShape(shape105(node, tokens))
    case 106: return AnyShape(shape106(node, tokens))
    case 107: return AnyShape(shape107(node, tokens))
    case 108: return AnyShape(shape108(node, tokens))
    case 109: return AnyShape(shape109(node, tokens))
    case 110: return AnyShape(shape110(node, tokens))
    case 111: return AnyShape(shape111(node, tokens))
    case 112: return AnyShape(shape112(node, tokens))
    case 113: return AnyShape(shape113(node, tokens))
    case 114: return AnyShape(shape114(node, tokens))
    case 115: return AnyShape(shape115(node, tokens))
    case 116: return AnyShape(shape116(node, tokens))
    case 117: return AnyShape(shape117(node, tokens))
    case 118: return AnyShape(shape118(node, tokens))
    case 119: return AnyShape(shape119(node, tokens))
    case 120: return AnyShape(shape120(node, tokens))
    case 121: return AnyShape(shape121(node, tokens))
    case 122: return AnyShape(shape122(node, tokens))
    case 123: return AnyShape(shape123(node, tokens))
    case 136: return AnyShape(shape136(node, tokens))
    case 146: return AnyShape(shape146(node, tokens))
    case 147: return AnyShape(shape147(node, tokens))
    case 317: return AnyShape(shape317(node, tokens))
    case 342: return AnyShape(shape342(node, tokens))
    case 343: return AnyShape(shape343(node, tokens))
    case 354: return AnyShape(shape354(node, tokens))
    case 356: return AnyShape(shape356(node, tokens))
    case 510: if #available(macOS 27.0, iOS 27.0, *) { return AnyShape(shape510(node, tokens)) } else { return AnyShape(Rectangle()) }
    case 533: return AnyShape(shape533(node, tokens))
    case 535: return AnyShape(shape535(node, tokens))
    default: return AnyShape(Rectangle())
    }
}

@MainActor @inline(never)
private func shape5(_ node: ViewNode, _ tokens: RenderContext) -> AnyShape {
    AnyShape(shapeArgument(node.view(0), tokens))
}

@MainActor @inline(never)
private func shape43(_ node: ViewNode, _ tokens: RenderContext) -> ButtonBorderShape {
    ButtonBorderShape.buttonBorder
}

@MainActor @inline(never)
private func shape44(_ node: ViewNode, _ tokens: RenderContext) -> Capsule {
    Capsule.capsule
}

@MainActor @inline(never)
private func shape45(_ node: ViewNode, _ tokens: RenderContext) -> Capsule {
    Capsule.capsule(style: (valueArgument_RoundedCornerStyle(node.argumentValue(0), tokens) ?? value_RoundedCornerStyle(0, tokens)))
}

@MainActor @inline(never)
private func shape46(_ node: ViewNode, _ tokens: RenderContext) -> Capsule {
    Capsule(style: (valueArgument_RoundedCornerStyle(node.argumentValue(0), tokens) ?? .continuous))
}

@MainActor @inline(never)
private func shape91(_ node: ViewNode, _ tokens: RenderContext) -> Circle {
    Circle.circle
}

@MainActor @inline(never)
private func shape92(_ node: ViewNode, _ tokens: RenderContext) -> Circle {
    Circle()
}

@MainActor @inline(never)
private func shape105(_ node: ViewNode, _ tokens: RenderContext) -> ConcentricRectangle {
    ConcentricRectangle()
}

@MainActor @inline(never)
private func shape106(_ node: ViewNode, _ tokens: RenderContext) -> ConcentricRectangle {
    ConcentricRectangle(corners: (valueArgument_Edge_Corner_Style(node.argumentValue(0), tokens) ?? value_Edge_Corner_Style(0, tokens)), isUniform: (node.bool(1) ?? false))
}

@MainActor @inline(never)
private func shape107(_ node: ViewNode, _ tokens: RenderContext) -> ConcentricRectangle {
    ConcentricRectangle(topLeadingCorner: (valueArgument_Edge_Corner_Style(node.argumentValue(0), tokens) ?? .concentric), topTrailingCorner: (valueArgument_Edge_Corner_Style(node.argumentValue(1), tokens) ?? .concentric), bottomLeadingCorner: (valueArgument_Edge_Corner_Style(node.argumentValue(2), tokens) ?? .concentric), bottomTrailingCorner: (valueArgument_Edge_Corner_Style(node.argumentValue(3), tokens) ?? .concentric))
}

@MainActor @inline(never)
private func shape108(_ node: ViewNode, _ tokens: RenderContext) -> ConcentricRectangle {
    ConcentricRectangle(uniformBottomCorners: (valueArgument_Edge_Corner_Style(node.argumentValue(0), tokens) ?? .concentric), topLeadingCorner: (valueArgument_Edge_Corner_Style(node.argumentValue(1), tokens) ?? .concentric), topTrailingCorner: (valueArgument_Edge_Corner_Style(node.argumentValue(2), tokens) ?? .concentric))
}

@MainActor @inline(never)
private func shape109(_ node: ViewNode, _ tokens: RenderContext) -> ConcentricRectangle {
    ConcentricRectangle(uniformLeadingCorners: (valueArgument_Edge_Corner_Style(node.argumentValue(0), tokens) ?? .concentric), topTrailingCorner: (valueArgument_Edge_Corner_Style(node.argumentValue(1), tokens) ?? .concentric), bottomTrailingCorner: (valueArgument_Edge_Corner_Style(node.argumentValue(2), tokens) ?? .concentric))
}

@MainActor @inline(never)
private func shape110(_ node: ViewNode, _ tokens: RenderContext) -> ConcentricRectangle {
    ConcentricRectangle(uniformLeadingCorners: (valueArgument_Edge_Corner_Style(node.argumentValue(0), tokens) ?? .concentric), uniformTrailingCorners: (valueArgument_Edge_Corner_Style(node.argumentValue(1), tokens) ?? .concentric))
}

@MainActor @inline(never)
private func shape111(_ node: ViewNode, _ tokens: RenderContext) -> ConcentricRectangle {
    ConcentricRectangle(uniformTopCorners: (valueArgument_Edge_Corner_Style(node.argumentValue(0), tokens) ?? .concentric), bottomLeadingCorner: (valueArgument_Edge_Corner_Style(node.argumentValue(1), tokens) ?? .concentric), bottomTrailingCorner: (valueArgument_Edge_Corner_Style(node.argumentValue(2), tokens) ?? .concentric))
}

@MainActor @inline(never)
private func shape112(_ node: ViewNode, _ tokens: RenderContext) -> ConcentricRectangle {
    ConcentricRectangle(uniformTopCorners: (valueArgument_Edge_Corner_Style(node.argumentValue(0), tokens) ?? .concentric), uniformBottomCorners: (valueArgument_Edge_Corner_Style(node.argumentValue(1), tokens) ?? .concentric))
}

@MainActor @inline(never)
private func shape113(_ node: ViewNode, _ tokens: RenderContext) -> ConcentricRectangle {
    ConcentricRectangle(uniformTrailingCorners: (valueArgument_Edge_Corner_Style(node.argumentValue(0), tokens) ?? .concentric), topLeadingCorner: (valueArgument_Edge_Corner_Style(node.argumentValue(1), tokens) ?? .concentric), bottomLeadingCorner: (valueArgument_Edge_Corner_Style(node.argumentValue(2), tokens) ?? .concentric))
}

@MainActor @inline(never)
private func shape114(_ node: ViewNode, _ tokens: RenderContext) -> ConcentricRectangle {
    ConcentricRectangle.rect(corners: (valueArgument_Edge_Corner_Style(node.argumentValue(0), tokens) ?? value_Edge_Corner_Style(0, tokens)), isUniform: (node.bool(1) ?? false))
}

@MainActor @inline(never)
private func shape115(_ node: ViewNode, _ tokens: RenderContext) -> ConcentricRectangle {
    ConcentricRectangle.rect(topLeadingCorner: (valueArgument_Edge_Corner_Style(node.argumentValue(0), tokens) ?? value_Edge_Corner_Style(0, tokens)), topTrailingCorner: (valueArgument_Edge_Corner_Style(node.argumentValue(1), tokens) ?? value_Edge_Corner_Style(0, tokens)), bottomLeadingCorner: (valueArgument_Edge_Corner_Style(node.argumentValue(2), tokens) ?? value_Edge_Corner_Style(0, tokens)), bottomTrailingCorner: (valueArgument_Edge_Corner_Style(node.argumentValue(3), tokens) ?? value_Edge_Corner_Style(0, tokens)))
}

@MainActor @inline(never)
private func shape116(_ node: ViewNode, _ tokens: RenderContext) -> ConcentricRectangle {
    ConcentricRectangle.rect(uniformBottomCorners: (valueArgument_Edge_Corner_Style(node.argumentValue(0), tokens) ?? value_Edge_Corner_Style(0, tokens)), topLeadingCorner: (valueArgument_Edge_Corner_Style(node.argumentValue(1), tokens) ?? value_Edge_Corner_Style(0, tokens)), topTrailingCorner: (valueArgument_Edge_Corner_Style(node.argumentValue(2), tokens) ?? value_Edge_Corner_Style(0, tokens)))
}

@MainActor @inline(never)
private func shape117(_ node: ViewNode, _ tokens: RenderContext) -> ConcentricRectangle {
    ConcentricRectangle.rect(uniformLeadingCorners: (valueArgument_Edge_Corner_Style(node.argumentValue(0), tokens) ?? value_Edge_Corner_Style(0, tokens)), topTrailingCorner: (valueArgument_Edge_Corner_Style(node.argumentValue(1), tokens) ?? value_Edge_Corner_Style(0, tokens)), bottomTrailingCorner: (valueArgument_Edge_Corner_Style(node.argumentValue(2), tokens) ?? value_Edge_Corner_Style(0, tokens)))
}

@MainActor @inline(never)
private func shape118(_ node: ViewNode, _ tokens: RenderContext) -> ConcentricRectangle {
    ConcentricRectangle.rect(uniformLeadingCorners: (valueArgument_Edge_Corner_Style(node.argumentValue(0), tokens) ?? value_Edge_Corner_Style(0, tokens)), uniformTrailingCorners: (valueArgument_Edge_Corner_Style(node.argumentValue(1), tokens) ?? value_Edge_Corner_Style(0, tokens)))
}

@MainActor @inline(never)
private func shape119(_ node: ViewNode, _ tokens: RenderContext) -> ConcentricRectangle {
    ConcentricRectangle.rect(uniformTopCorners: (valueArgument_Edge_Corner_Style(node.argumentValue(0), tokens) ?? value_Edge_Corner_Style(0, tokens)), bottomLeadingCorner: (valueArgument_Edge_Corner_Style(node.argumentValue(1), tokens) ?? value_Edge_Corner_Style(0, tokens)), bottomTrailingCorner: (valueArgument_Edge_Corner_Style(node.argumentValue(2), tokens) ?? value_Edge_Corner_Style(0, tokens)))
}

@MainActor @inline(never)
private func shape120(_ node: ViewNode, _ tokens: RenderContext) -> ConcentricRectangle {
    ConcentricRectangle.rect(uniformTopCorners: (valueArgument_Edge_Corner_Style(node.argumentValue(0), tokens) ?? value_Edge_Corner_Style(0, tokens)), uniformBottomCorners: (valueArgument_Edge_Corner_Style(node.argumentValue(1), tokens) ?? value_Edge_Corner_Style(0, tokens)))
}

@MainActor @inline(never)
private func shape121(_ node: ViewNode, _ tokens: RenderContext) -> ConcentricRectangle {
    ConcentricRectangle.rect(uniformTrailingCorners: (valueArgument_Edge_Corner_Style(node.argumentValue(0), tokens) ?? value_Edge_Corner_Style(0, tokens)), topLeadingCorner: (valueArgument_Edge_Corner_Style(node.argumentValue(1), tokens) ?? value_Edge_Corner_Style(0, tokens)), bottomLeadingCorner: (valueArgument_Edge_Corner_Style(node.argumentValue(2), tokens) ?? value_Edge_Corner_Style(0, tokens)))
}

@MainActor @inline(never)
private func shape122(_ node: ViewNode, _ tokens: RenderContext) -> ContainerRelativeShape {
    ContainerRelativeShape.containerRelative
}

@MainActor @inline(never)
private func shape123(_ node: ViewNode, _ tokens: RenderContext) -> ContainerRelativeShape {
    ContainerRelativeShape()
}

@MainActor @inline(never)
private func shape136(_ node: ViewNode, _ tokens: RenderContext) -> DefaultGlassEffectShape {
    DefaultGlassEffectShape()
}

@MainActor @inline(never)
private func shape146(_ node: ViewNode, _ tokens: RenderContext) -> Ellipse {
    Ellipse.ellipse
}

@MainActor @inline(never)
private func shape147(_ node: ViewNode, _ tokens: RenderContext) -> Ellipse {
    Ellipse()
}

@MainActor @inline(never)
private func shape317(_ node: ViewNode, _ tokens: RenderContext) -> Path {
    Path()
}

@MainActor @inline(never)
private func shape342(_ node: ViewNode, _ tokens: RenderContext) -> Rectangle {
    Rectangle()
}

@MainActor @inline(never)
private func shape343(_ node: ViewNode, _ tokens: RenderContext) -> Rectangle {
    Rectangle.rect
}

@MainActor @inline(never)
private func shape354(_ node: ViewNode, _ tokens: RenderContext) -> RoundedRectangle {
    RoundedRectangle(cornerRadius: (node.cgFloat(0) ?? 0), style: (valueArgument_RoundedCornerStyle(node.argumentValue(1), tokens) ?? .continuous))
}

@MainActor @inline(never)
private func shape356(_ node: ViewNode, _ tokens: RenderContext) -> RoundedRectangle {
    RoundedRectangle.rect(cornerRadius: (node.cgFloat(0) ?? 0), style: (valueArgument_RoundedCornerStyle(node.argumentValue(1), tokens) ?? .continuous))
}

@available(macOS 27.0, iOS 27.0, *)
@MainActor @inline(never)
private func shape510(_ node: ViewNode, _ tokens: RenderContext) -> TextInputBorderShape {
    TextInputBorderShape.textInputBorder
}

@MainActor @inline(never)
private func shape533(_ node: ViewNode, _ tokens: RenderContext) -> UnevenRoundedRectangle {
    UnevenRoundedRectangle(topLeadingRadius: (node.cgFloat(0) ?? 0), bottomLeadingRadius: (node.cgFloat(1) ?? 0), bottomTrailingRadius: (node.cgFloat(2) ?? 0), topTrailingRadius: (node.cgFloat(3) ?? 0), style: (valueArgument_RoundedCornerStyle(node.argumentValue(4), tokens) ?? .continuous))
}

@MainActor @inline(never)
private func shape535(_ node: ViewNode, _ tokens: RenderContext) -> UnevenRoundedRectangle {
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

@available(macOS 27.1, iOS 27.1, *)
@MainActor @inline(never)
private func view13(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(ArrangementView(primary: { ChildViews(nodes: node.views(0), tokens: tokens) }, secondary: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func chart14(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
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
private func chart15(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch (node.plottableKind(0)) {
    case (.string): return AnyChartContent(BarMark(x: node.plottable(0, as: String.self), yStart: node.cgFloat(1), yEnd: node.cgFloat(2), width: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(4), tokens) ?? .standard)))
    case (.int): return AnyChartContent(BarMark(x: node.plottable(0, as: Int.self), yStart: node.cgFloat(1), yEnd: node.cgFloat(2), width: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(4), tokens) ?? .standard)))
    default: return AnyChartContent(BarMark(x: node.plottable(0, as: Double.self), yStart: node.cgFloat(1), yEnd: node.cgFloat(2), width: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(4), tokens) ?? .standard)))
    }
}

@MainActor @inline(never)
private func chart16(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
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
private func chart17(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch (node.plottableKind(2)) {
    case (.string): return AnyChartContent(BarMark(xStart: node.cgFloat(0), xEnd: node.cgFloat(1), y: node.plottable(2, as: String.self), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(4), tokens) ?? .standard)))
    case (.int): return AnyChartContent(BarMark(xStart: node.cgFloat(0), xEnd: node.cgFloat(1), y: node.plottable(2, as: Int.self), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(4), tokens) ?? .standard)))
    default: return AnyChartContent(BarMark(xStart: node.cgFloat(0), xEnd: node.cgFloat(1), y: node.plottable(2, as: Double.self), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(4), tokens) ?? .standard)))
    }
}

@MainActor @inline(never)
private func chart18(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch (node.plottableKind(2)) {
    case (.string): return AnyChartContent(BarMark(xStart: node.cgFloat(0), xEnd: node.cgFloat(1), yStart: node.plottable(2, as: String.self), yEnd: node.plottable(3, as: String.self)))
    case (.int): return AnyChartContent(BarMark(xStart: node.cgFloat(0), xEnd: node.cgFloat(1), yStart: node.plottable(2, as: Int.self), yEnd: node.plottable(3, as: Int.self)))
    default: return AnyChartContent(BarMark(xStart: node.cgFloat(0), xEnd: node.cgFloat(1), yStart: node.plottable(2, as: Double.self), yEnd: node.plottable(3, as: Double.self)))
    }
}

@MainActor @inline(never)
private func chart19(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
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
private func chart20(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch (node.plottableKind(0)) {
    case (.string): return AnyChartContent(BarMark(xStart: node.plottable(0, as: String.self), xEnd: node.plottable(1, as: String.self), yStart: node.cgFloat(2), yEnd: node.cgFloat(3)))
    case (.int): return AnyChartContent(BarMark(xStart: node.plottable(0, as: Int.self), xEnd: node.plottable(1, as: Int.self), yStart: node.cgFloat(2), yEnd: node.cgFloat(3)))
    default: return AnyChartContent(BarMark(xStart: node.plottable(0, as: Double.self), xEnd: node.plottable(1, as: Double.self), yStart: node.cgFloat(2), yEnd: node.cgFloat(3)))
    }
}

@MainActor @inline(never)
private func view21(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Button((node.key(0, tokens) ?? LocalizedStringKey("")), action: { tokens.perform(node.action(1)) }))
}

@MainActor @inline(never)
private func view24(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Button((node.key(0, tokens) ?? LocalizedStringKey("")), role: valueArgument_ButtonRole(node.argumentValue(1), tokens), action: { tokens.perform(node.action(2)) }))
}

@MainActor @inline(never)
private func view27(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Button((node.resource(0) ?? LocalizedStringResource(stringLiteral: "")), action: { tokens.perform(node.action(1)) }))
}

@MainActor @inline(never)
private func view30(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Button((node.resource(0) ?? LocalizedStringResource(stringLiteral: "")), role: valueArgument_ButtonRole(node.argumentValue(1), tokens), action: { tokens.perform(node.action(2)) }))
}

@MainActor @inline(never)
private func view33(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Button((node.string(0) ?? ""), action: { tokens.perform(node.action(1)) }))
}

@MainActor @inline(never)
private func view36(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Button((node.string(0) ?? ""), role: valueArgument_ButtonRole(node.argumentValue(1), tokens), action: { tokens.perform(node.action(2)) }))
}

@MainActor @inline(never)
private func view40(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Button(action: { tokens.perform(node.action(0)) }, label: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view42(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Button(role: valueArgument_ButtonRole(node.argumentValue(0), tokens), action: { tokens.perform(node.action(1)) }, label: { ChildViews(nodes: node.views(2), tokens: tokens) }))
}

@MainActor @inline(never)
private func view43(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(ButtonBorderShape.buttonBorder)
}

@MainActor @inline(never)
private func view44(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Capsule.capsule)
}

@MainActor @inline(never)
private func view45(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Capsule.capsule(style: (valueArgument_RoundedCornerStyle(node.argumentValue(0), tokens) ?? value_RoundedCornerStyle(0, tokens))))
}

@MainActor @inline(never)
private func view46(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Capsule(style: (valueArgument_RoundedCornerStyle(node.argumentValue(0), tokens) ?? .continuous)))
}

@MainActor @inline(never)
private func view49(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Chart(content: { ChartChildren(nodes: node.views(0), tokens: tokens) }))
}

@MainActor @inline(never)
private func chart50(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    AnyChartContent(renderChartContent(node.view(0), tokens).accessibilityHidden((node.bool(1) ?? false)))
}

@MainActor @inline(never)
private func chart51(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    AnyChartContent(renderChartContent(node.view(0), tokens).accessibilityIdentifier((node.string(1) ?? "")))
}

@MainActor @inline(never)
private func chart52(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    AnyChartContent(renderChartContent(node.view(0), tokens).accessibilityLabel((node.key(1, tokens) ?? LocalizedStringKey(""))))
}

@MainActor @inline(never)
private func chart53(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    AnyChartContent(renderChartContent(node.view(0), tokens).accessibilityLabel((node.resource(1) ?? LocalizedStringResource(stringLiteral: ""))))
}

@MainActor @inline(never)
private func chart54(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    AnyChartContent(renderChartContent(node.view(0), tokens).accessibilityLabel((node.string(1) ?? "")))
}

@MainActor @inline(never)
private func chart56(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    AnyChartContent(renderChartContent(node.view(0), tokens).accessibilityValue((node.key(1, tokens) ?? LocalizedStringKey(""))))
}

@MainActor @inline(never)
private func chart57(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    AnyChartContent(renderChartContent(node.view(0), tokens).accessibilityValue((node.resource(1) ?? LocalizedStringResource(stringLiteral: ""))))
}

@MainActor @inline(never)
private func chart58(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    AnyChartContent(renderChartContent(node.view(0), tokens).accessibilityValue((node.string(1) ?? "")))
}

@MainActor @inline(never)
private func chart60(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    AnyChartContent(renderChartContent(node.view(0), tokens).alignsMarkStylesWithPlotArea((node.bool(1) ?? true)))
}

@MainActor @inline(never)
private func chart62(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    AnyChartContent(renderChartContent(node.view(0), tokens).annotation(position: (valueArgument_AnnotationPosition(node.argumentValue(1), tokens) ?? .automatic), alignment: (valueArgument_Alignment(node.argumentValue(2), tokens) ?? .center), spacing: node.cgFloat(3), content: { ChildViews(nodes: node.views(4), tokens: tokens) }))
}

@MainActor @inline(never)
private func chart64(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    AnyChartContent(renderChartContent(node.view(0), tokens).annotation(position: (valueArgument_AnnotationPosition(node.argumentValue(1), tokens) ?? .automatic), alignment: (valueArgument_Alignment(node.argumentValue(2), tokens) ?? .center), spacing: node.cgFloat(3), overflowResolution: (valueArgument_AnnotationOverflowResolution(node.argumentValue(4), tokens) ?? value_AnnotationOverflowResolution(0, tokens)), content: { ChildViews(nodes: node.views(5), tokens: tokens) }))
}

@MainActor @inline(never)
private func chart65(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    AnyChartContent(renderChartContent(node.view(0), tokens).blur(radius: (node.cgFloat(1) ?? 0)))
}

@MainActor @inline(never)
private func chart66(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    AnyChartContent(renderChartContent(node.view(0), tokens).clipShape(shapeArgument(node.view(1), tokens)))
}

@MainActor @inline(never)
private func chart67(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    AnyChartContent(renderChartContent(node.view(0), tokens).compositingLayer())
}

@MainActor @inline(never)
private func chart69(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    AnyChartContent(renderChartContent(node.view(0), tokens).cornerRadius((node.cgFloat(1) ?? 0), style: (valueArgument_RoundedCornerStyle(node.argumentValue(2), tokens) ?? .continuous)))
}

@MainActor @inline(never)
private func chart70(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    AnyChartContent(renderChartContent(node.view(0), tokens).foregroundStyle((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens))))
}

@MainActor @inline(never)
private func chart71(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch (node.plottableKind(1)) {
    case (.string): return AnyChartContent(renderChartContent(node.view(0), tokens).foregroundStyle(by: node.plottable(1, as: String.self)))
    case (.int): return AnyChartContent(renderChartContent(node.view(0), tokens).foregroundStyle(by: node.plottable(1, as: Int.self)))
    default: return AnyChartContent(renderChartContent(node.view(0), tokens).foregroundStyle(by: node.plottable(1, as: Double.self)))
    }
}

@MainActor @inline(never)
private func chart72(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    AnyChartContent(renderChartContent(node.view(0), tokens).interpolationMethod((valueArgument_InterpolationMethod(node.argumentValue(1), tokens) ?? value_InterpolationMethod(0, tokens))))
}

@MainActor @inline(never)
private func chart74(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch (node.plottableKind(1)) {
    case (.string): return AnyChartContent(renderChartContent(node.view(0), tokens).lineStyle(by: node.plottable(1, as: String.self)))
    case (.int): return AnyChartContent(renderChartContent(node.view(0), tokens).lineStyle(by: node.plottable(1, as: Int.self)))
    default: return AnyChartContent(renderChartContent(node.view(0), tokens).lineStyle(by: node.plottable(1, as: Double.self)))
    }
}

@MainActor @inline(never)
private func chart75(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    AnyChartContent(renderChartContent(node.view(0), tokens).mask(content: { ChartChildren(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func chart77(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    AnyChartContent(renderChartContent(node.view(0), tokens).offset(x: (node.cgFloat(1) ?? 0), y: (node.cgFloat(2) ?? 0)))
}

@MainActor @inline(never)
private func chart78(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    AnyChartContent(renderChartContent(node.view(0), tokens).offset(x: (node.cgFloat(1) ?? 0), yStart: (node.cgFloat(2) ?? 0), yEnd: (node.cgFloat(3) ?? 0)))
}

@MainActor @inline(never)
private func chart79(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    AnyChartContent(renderChartContent(node.view(0), tokens).offset(xStart: (node.cgFloat(1) ?? 0), xEnd: (node.cgFloat(2) ?? 0), y: (node.cgFloat(3) ?? 0)))
}

@MainActor @inline(never)
private func chart80(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    AnyChartContent(renderChartContent(node.view(0), tokens).offset(xStart: (node.cgFloat(1) ?? 0), xEnd: (node.cgFloat(2) ?? 0), yStart: (node.cgFloat(3) ?? 0), yEnd: (node.cgFloat(4) ?? 0)))
}

@MainActor @inline(never)
private func chart81(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    AnyChartContent(renderChartContent(node.view(0), tokens).opacity((node.double(1) ?? 0)))
}

@MainActor @inline(never)
private func chart82(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch (node.plottableKind(1)) {
    case (.string): return AnyChartContent(renderChartContent(node.view(0), tokens).position(by: node.plottable(1, as: String.self), axis: valueArgument_Axis(node.argumentValue(2), tokens), span: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    case (.int): return AnyChartContent(renderChartContent(node.view(0), tokens).position(by: node.plottable(1, as: Int.self), axis: valueArgument_Axis(node.argumentValue(2), tokens), span: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    default: return AnyChartContent(renderChartContent(node.view(0), tokens).position(by: node.plottable(1, as: Double.self), axis: valueArgument_Axis(node.argumentValue(2), tokens), span: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    }
}

@MainActor @inline(never)
private func chart83(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    AnyChartContent(renderChartContent(node.view(0), tokens).shadow(color: (valueArgument_Color(node.argumentValue(1), tokens) ?? Color(.sRGBLinear, white: 0, opacity: 0.33)), radius: (node.cgFloat(2) ?? 0), x: (node.cgFloat(3) ?? 0), y: (node.cgFloat(4) ?? 0)))
}

@MainActor @inline(never)
private func chart85(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch (node.plottableKind(1)) {
    case (.string): return AnyChartContent(renderChartContent(node.view(0), tokens).symbol(by: node.plottable(1, as: String.self)))
    case (.int): return AnyChartContent(renderChartContent(node.view(0), tokens).symbol(by: node.plottable(1, as: Int.self)))
    default: return AnyChartContent(renderChartContent(node.view(0), tokens).symbol(by: node.plottable(1, as: Double.self)))
    }
}

@MainActor @inline(never)
private func chart86(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    AnyChartContent(renderChartContent(node.view(0), tokens).symbol(symbol: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func chart87(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    AnyChartContent(renderChartContent(node.view(0), tokens).symbolSize((node.cgFloat(1) ?? 0)))
}

@MainActor @inline(never)
private func chart89(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch (node.plottableKind(1)) {
    case (.string): return AnyChartContent(renderChartContent(node.view(0), tokens).symbolSize(by: node.plottable(1, as: String.self)))
    case (.int): return AnyChartContent(renderChartContent(node.view(0), tokens).symbolSize(by: node.plottable(1, as: Int.self)))
    default: return AnyChartContent(renderChartContent(node.view(0), tokens).symbolSize(by: node.plottable(1, as: Double.self)))
    }
}

@MainActor @inline(never)
private func chart90(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    AnyChartContent(renderChartContent(node.view(0), tokens).zIndex((node.double(1) ?? 0)))
}

@MainActor @inline(never)
private func view91(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Circle.circle)
}

@MainActor @inline(never)
private func view92(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Circle())
}

@MainActor @inline(never)
private func value93(_ node: ViewNode, _ tokens: RenderContext) -> Color? {
    valueArgument_Color(node.argumentValue(0), tokens)?.exposureAdjust((node.double(1) ?? 0))
}

@MainActor @inline(never)
private func value94(_ node: ViewNode, _ tokens: RenderContext) -> Color? {
    valueArgument_Color(node.argumentValue(0), tokens)?.headroom(node.double(1))
}

@MainActor @inline(never)
private func view95(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Color((node.string(0) ?? "")))
}

@MainActor @inline(never)
private func value95(_ node: ViewNode, _ tokens: RenderContext) -> Color? {
    Color((node.string(0) ?? ""))
}

@MainActor @inline(never)
private func view97(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Color((valueArgument_Color_RGBColorSpace(node.argumentValue(0), tokens) ?? .sRGB), red: (node.double(1) ?? 0), green: (node.double(2) ?? 0), blue: (node.double(3) ?? 0), opacity: (node.double(4) ?? 1)))
}

@MainActor @inline(never)
private func value97(_ node: ViewNode, _ tokens: RenderContext) -> Color? {
    Color((valueArgument_Color_RGBColorSpace(node.argumentValue(0), tokens) ?? .sRGB), red: (node.double(1) ?? 0), green: (node.double(2) ?? 0), blue: (node.double(3) ?? 0), opacity: (node.double(4) ?? 1))
}

@MainActor @inline(never)
private func view98(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Color((valueArgument_Color_RGBColorSpace(node.argumentValue(0), tokens) ?? .sRGB), white: (node.double(1) ?? 0), opacity: (node.double(2) ?? 1)))
}

@MainActor @inline(never)
private func value98(_ node: ViewNode, _ tokens: RenderContext) -> Color? {
    Color((valueArgument_Color_RGBColorSpace(node.argumentValue(0), tokens) ?? .sRGB), white: (node.double(1) ?? 0), opacity: (node.double(2) ?? 1))
}

@MainActor @inline(never)
private func view99(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Color((valueArgument_ShapeStyleColor(node.argumentValue(0), tokens) ?? value_ShapeStyleColor(0, tokens))))
}

@MainActor @inline(never)
private func value99(_ node: ViewNode, _ tokens: RenderContext) -> Color? {
    Color((valueArgument_ShapeStyleColor(node.argumentValue(0), tokens) ?? value_ShapeStyleColor(0, tokens)))
}

@MainActor @inline(never)
private func view101(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Color(hue: (node.double(0) ?? 0), saturation: (node.double(1) ?? 0), brightness: (node.double(2) ?? 0), opacity: (node.double(3) ?? 1)))
}

@MainActor @inline(never)
private func value101(_ node: ViewNode, _ tokens: RenderContext) -> Color? {
    Color(hue: (node.double(0) ?? 0), saturation: (node.double(1) ?? 0), brightness: (node.double(2) ?? 0), opacity: (node.double(3) ?? 1))
}

@MainActor @inline(never)
private func value103(_ node: ViewNode, _ tokens: RenderContext) -> Color? {
    valueArgument_Color(node.argumentValue(0), tokens)?.mix(with: (valueArgument_Color(node.argumentValue(1), tokens) ?? value_Color(0, tokens)), by: (node.double(2) ?? 0), in: (valueArgument_Gradient_ColorSpace(node.argumentValue(3), tokens) ?? .perceptual))
}

@MainActor @inline(never)
private func value104(_ node: ViewNode, _ tokens: RenderContext) -> Color? {
    valueArgument_Color(node.argumentValue(0), tokens)?.opacity((node.double(1) ?? 0))
}

@MainActor @inline(never)
private func view105(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(ConcentricRectangle())
}

@MainActor @inline(never)
private func view106(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(ConcentricRectangle(corners: (valueArgument_Edge_Corner_Style(node.argumentValue(0), tokens) ?? value_Edge_Corner_Style(0, tokens)), isUniform: (node.bool(1) ?? false)))
}

@MainActor @inline(never)
private func view107(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(ConcentricRectangle(topLeadingCorner: (valueArgument_Edge_Corner_Style(node.argumentValue(0), tokens) ?? .concentric), topTrailingCorner: (valueArgument_Edge_Corner_Style(node.argumentValue(1), tokens) ?? .concentric), bottomLeadingCorner: (valueArgument_Edge_Corner_Style(node.argumentValue(2), tokens) ?? .concentric), bottomTrailingCorner: (valueArgument_Edge_Corner_Style(node.argumentValue(3), tokens) ?? .concentric)))
}

@MainActor @inline(never)
private func view108(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(ConcentricRectangle(uniformBottomCorners: (valueArgument_Edge_Corner_Style(node.argumentValue(0), tokens) ?? .concentric), topLeadingCorner: (valueArgument_Edge_Corner_Style(node.argumentValue(1), tokens) ?? .concentric), topTrailingCorner: (valueArgument_Edge_Corner_Style(node.argumentValue(2), tokens) ?? .concentric)))
}

@MainActor @inline(never)
private func view109(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(ConcentricRectangle(uniformLeadingCorners: (valueArgument_Edge_Corner_Style(node.argumentValue(0), tokens) ?? .concentric), topTrailingCorner: (valueArgument_Edge_Corner_Style(node.argumentValue(1), tokens) ?? .concentric), bottomTrailingCorner: (valueArgument_Edge_Corner_Style(node.argumentValue(2), tokens) ?? .concentric)))
}

@MainActor @inline(never)
private func view110(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(ConcentricRectangle(uniformLeadingCorners: (valueArgument_Edge_Corner_Style(node.argumentValue(0), tokens) ?? .concentric), uniformTrailingCorners: (valueArgument_Edge_Corner_Style(node.argumentValue(1), tokens) ?? .concentric)))
}

@MainActor @inline(never)
private func view111(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(ConcentricRectangle(uniformTopCorners: (valueArgument_Edge_Corner_Style(node.argumentValue(0), tokens) ?? .concentric), bottomLeadingCorner: (valueArgument_Edge_Corner_Style(node.argumentValue(1), tokens) ?? .concentric), bottomTrailingCorner: (valueArgument_Edge_Corner_Style(node.argumentValue(2), tokens) ?? .concentric)))
}

@MainActor @inline(never)
private func view112(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(ConcentricRectangle(uniformTopCorners: (valueArgument_Edge_Corner_Style(node.argumentValue(0), tokens) ?? .concentric), uniformBottomCorners: (valueArgument_Edge_Corner_Style(node.argumentValue(1), tokens) ?? .concentric)))
}

@MainActor @inline(never)
private func view113(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(ConcentricRectangle(uniformTrailingCorners: (valueArgument_Edge_Corner_Style(node.argumentValue(0), tokens) ?? .concentric), topLeadingCorner: (valueArgument_Edge_Corner_Style(node.argumentValue(1), tokens) ?? .concentric), bottomLeadingCorner: (valueArgument_Edge_Corner_Style(node.argumentValue(2), tokens) ?? .concentric)))
}

@MainActor @inline(never)
private func view114(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(ConcentricRectangle.rect(corners: (valueArgument_Edge_Corner_Style(node.argumentValue(0), tokens) ?? value_Edge_Corner_Style(0, tokens)), isUniform: (node.bool(1) ?? false)))
}

@MainActor @inline(never)
private func view115(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(ConcentricRectangle.rect(topLeadingCorner: (valueArgument_Edge_Corner_Style(node.argumentValue(0), tokens) ?? value_Edge_Corner_Style(0, tokens)), topTrailingCorner: (valueArgument_Edge_Corner_Style(node.argumentValue(1), tokens) ?? value_Edge_Corner_Style(0, tokens)), bottomLeadingCorner: (valueArgument_Edge_Corner_Style(node.argumentValue(2), tokens) ?? value_Edge_Corner_Style(0, tokens)), bottomTrailingCorner: (valueArgument_Edge_Corner_Style(node.argumentValue(3), tokens) ?? value_Edge_Corner_Style(0, tokens))))
}

@MainActor @inline(never)
private func view116(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(ConcentricRectangle.rect(uniformBottomCorners: (valueArgument_Edge_Corner_Style(node.argumentValue(0), tokens) ?? value_Edge_Corner_Style(0, tokens)), topLeadingCorner: (valueArgument_Edge_Corner_Style(node.argumentValue(1), tokens) ?? value_Edge_Corner_Style(0, tokens)), topTrailingCorner: (valueArgument_Edge_Corner_Style(node.argumentValue(2), tokens) ?? value_Edge_Corner_Style(0, tokens))))
}

@MainActor @inline(never)
private func view117(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(ConcentricRectangle.rect(uniformLeadingCorners: (valueArgument_Edge_Corner_Style(node.argumentValue(0), tokens) ?? value_Edge_Corner_Style(0, tokens)), topTrailingCorner: (valueArgument_Edge_Corner_Style(node.argumentValue(1), tokens) ?? value_Edge_Corner_Style(0, tokens)), bottomTrailingCorner: (valueArgument_Edge_Corner_Style(node.argumentValue(2), tokens) ?? value_Edge_Corner_Style(0, tokens))))
}

@MainActor @inline(never)
private func view118(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(ConcentricRectangle.rect(uniformLeadingCorners: (valueArgument_Edge_Corner_Style(node.argumentValue(0), tokens) ?? value_Edge_Corner_Style(0, tokens)), uniformTrailingCorners: (valueArgument_Edge_Corner_Style(node.argumentValue(1), tokens) ?? value_Edge_Corner_Style(0, tokens))))
}

@MainActor @inline(never)
private func view119(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(ConcentricRectangle.rect(uniformTopCorners: (valueArgument_Edge_Corner_Style(node.argumentValue(0), tokens) ?? value_Edge_Corner_Style(0, tokens)), bottomLeadingCorner: (valueArgument_Edge_Corner_Style(node.argumentValue(1), tokens) ?? value_Edge_Corner_Style(0, tokens)), bottomTrailingCorner: (valueArgument_Edge_Corner_Style(node.argumentValue(2), tokens) ?? value_Edge_Corner_Style(0, tokens))))
}

@MainActor @inline(never)
private func view120(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(ConcentricRectangle.rect(uniformTopCorners: (valueArgument_Edge_Corner_Style(node.argumentValue(0), tokens) ?? value_Edge_Corner_Style(0, tokens)), uniformBottomCorners: (valueArgument_Edge_Corner_Style(node.argumentValue(1), tokens) ?? value_Edge_Corner_Style(0, tokens))))
}

@MainActor @inline(never)
private func view121(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(ConcentricRectangle.rect(uniformTrailingCorners: (valueArgument_Edge_Corner_Style(node.argumentValue(0), tokens) ?? value_Edge_Corner_Style(0, tokens)), topLeadingCorner: (valueArgument_Edge_Corner_Style(node.argumentValue(1), tokens) ?? value_Edge_Corner_Style(0, tokens)), bottomLeadingCorner: (valueArgument_Edge_Corner_Style(node.argumentValue(2), tokens) ?? value_Edge_Corner_Style(0, tokens))))
}

@MainActor @inline(never)
private func view122(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(ContainerRelativeShape.containerRelative)
}

@MainActor @inline(never)
private func view123(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(ContainerRelativeShape())
}

@MainActor @inline(never)
private func view124(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(ControlGroup((node.key(0, tokens) ?? LocalizedStringKey("")), content: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view126(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(ControlGroup((node.key(0, tokens) ?? LocalizedStringKey("")), systemImage: (node.string(1) ?? ""), content: { ChildViews(nodes: node.views(2), tokens: tokens) }))
}

@MainActor @inline(never)
private func view127(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(ControlGroup((node.resource(0) ?? LocalizedStringResource(stringLiteral: "")), content: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view129(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(ControlGroup((node.resource(0) ?? LocalizedStringResource(stringLiteral: "")), systemImage: (node.string(1) ?? ""), content: { ChildViews(nodes: node.views(2), tokens: tokens) }))
}

@MainActor @inline(never)
private func view130(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(ControlGroup((node.string(0) ?? ""), content: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view132(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(ControlGroup((node.string(0) ?? ""), systemImage: (node.string(1) ?? ""), content: { ChildViews(nodes: node.views(2), tokens: tokens) }))
}

@MainActor @inline(never)
private func view134(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(ControlGroup(content: { ChildViews(nodes: node.views(0), tokens: tokens) }))
}

@MainActor @inline(never)
private func view135(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(ControlGroup(content: { ChildViews(nodes: node.views(0), tokens: tokens) }, label: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view136(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(DefaultGlassEffectShape())
}

@MainActor @inline(never)
private func view137(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(DisclosureGroup((node.key(0, tokens) ?? LocalizedStringKey("")), content: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view139(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(DisclosureGroup((node.resource(0) ?? LocalizedStringResource(stringLiteral: "")), content: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view141(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(DisclosureGroup((node.string(0) ?? ""), content: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view143(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(DisclosureGroup(content: { ChildViews(nodes: node.views(0), tokens: tokens) }, label: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view145(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Divider())
}

@MainActor @inline(never)
private func view146(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Ellipse.ellipse)
}

@MainActor @inline(never)
private func view147(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Ellipse())
}

@MainActor @inline(never)
private func view148(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(EmptyView())
}

@MainActor @inline(never)
private func value149(_ node: ViewNode, _ tokens: RenderContext) -> Font? {
    valueArgument_Font(node.argumentValue(0), tokens)?.bold()
}

@MainActor @inline(never)
private func value150(_ node: ViewNode, _ tokens: RenderContext) -> Font? {
    valueArgument_Font(node.argumentValue(0), tokens)?.bold((node.bool(1) ?? false))
}

@MainActor @inline(never)
private func value151(_ node: ViewNode, _ tokens: RenderContext) -> Font? {
    Font.custom((node.string(0) ?? ""), fixedSize: (node.cgFloat(1) ?? 0))
}

@MainActor @inline(never)
private func value152(_ node: ViewNode, _ tokens: RenderContext) -> Font? {
    Font.custom((node.string(0) ?? ""), size: (node.cgFloat(1) ?? 0))
}

@MainActor @inline(never)
private func value153(_ node: ViewNode, _ tokens: RenderContext) -> Font? {
    Font.custom((node.string(0) ?? ""), size: (node.cgFloat(1) ?? 0), relativeTo: (valueArgument_Font_TextStyle(node.argumentValue(2), tokens) ?? value_Font_TextStyle(0, tokens)))
}

@MainActor @inline(never)
private func value154(_ node: ViewNode, _ tokens: RenderContext) -> Font? {
    valueArgument_Font(node.argumentValue(0), tokens)?.italic()
}

@MainActor @inline(never)
private func value155(_ node: ViewNode, _ tokens: RenderContext) -> Font? {
    valueArgument_Font(node.argumentValue(0), tokens)?.italic((node.bool(1) ?? false))
}

@MainActor @inline(never)
private func value156(_ node: ViewNode, _ tokens: RenderContext) -> Font? {
    valueArgument_Font(node.argumentValue(0), tokens)?.leading((valueArgument_Font_Leading(node.argumentValue(1), tokens) ?? value_Font_Leading(0, tokens)))
}

@MainActor @inline(never)
private func value157(_ node: ViewNode, _ tokens: RenderContext) -> Font? {
    valueArgument_Font(node.argumentValue(0), tokens)?.lowercaseSmallCaps()
}

@MainActor @inline(never)
private func value158(_ node: ViewNode, _ tokens: RenderContext) -> Font? {
    valueArgument_Font(node.argumentValue(0), tokens)?.lowercaseSmallCaps((node.bool(1) ?? false))
}

@MainActor @inline(never)
private func value159(_ node: ViewNode, _ tokens: RenderContext) -> Font? {
    valueArgument_Font(node.argumentValue(0), tokens)?.monospaced()
}

@MainActor @inline(never)
private func value160(_ node: ViewNode, _ tokens: RenderContext) -> Font? {
    valueArgument_Font(node.argumentValue(0), tokens)?.monospaced((node.bool(1) ?? false))
}

@MainActor @inline(never)
private func value161(_ node: ViewNode, _ tokens: RenderContext) -> Font? {
    valueArgument_Font(node.argumentValue(0), tokens)?.monospacedDigit()
}

@MainActor @inline(never)
private func value162(_ node: ViewNode, _ tokens: RenderContext) -> Font? {
    valueArgument_Font(node.argumentValue(0), tokens)?.pointSize((node.cgFloat(1) ?? 0))
}

@MainActor @inline(never)
private func value163(_ node: ViewNode, _ tokens: RenderContext) -> Font? {
    valueArgument_Font(node.argumentValue(0), tokens)?.scaled(by: (node.cgFloat(1) ?? 0))
}

@MainActor @inline(never)
private func value164(_ node: ViewNode, _ tokens: RenderContext) -> Font? {
    valueArgument_Font(node.argumentValue(0), tokens)?.smallCaps()
}

@MainActor @inline(never)
private func value165(_ node: ViewNode, _ tokens: RenderContext) -> Font? {
    valueArgument_Font(node.argumentValue(0), tokens)?.smallCaps((node.bool(1) ?? false))
}

@MainActor @inline(never)
private func value166(_ node: ViewNode, _ tokens: RenderContext) -> Font? {
    Font.system((valueArgument_Font_TextStyle(node.argumentValue(0), tokens) ?? value_Font_TextStyle(0, tokens)), design: (valueArgument_Font_Design(node.argumentValue(1), tokens) ?? .default))
}

@MainActor @inline(never)
private func value167(_ node: ViewNode, _ tokens: RenderContext) -> Font? {
    Font.system((valueArgument_Font_TextStyle(node.argumentValue(0), tokens) ?? value_Font_TextStyle(0, tokens)), design: valueArgument_Font_Design(node.argumentValue(1), tokens), weight: valueArgument_Font_Weight(node.argumentValue(2), tokens))
}

@MainActor @inline(never)
private func value168(_ node: ViewNode, _ tokens: RenderContext) -> Font? {
    Font.system(size: (node.cgFloat(0) ?? 0), weight: (valueArgument_Font_Weight(node.argumentValue(1), tokens) ?? .regular), design: (valueArgument_Font_Design(node.argumentValue(2), tokens) ?? .default))
}

@MainActor @inline(never)
private func value169(_ node: ViewNode, _ tokens: RenderContext) -> Font? {
    Font.system(size: (node.cgFloat(0) ?? 0), weight: valueArgument_Font_Weight(node.argumentValue(1), tokens), design: valueArgument_Font_Design(node.argumentValue(2), tokens))
}

@MainActor @inline(never)
private func value170(_ node: ViewNode, _ tokens: RenderContext) -> Font? {
    valueArgument_Font(node.argumentValue(0), tokens)?.uppercaseSmallCaps()
}

@MainActor @inline(never)
private func value171(_ node: ViewNode, _ tokens: RenderContext) -> Font? {
    valueArgument_Font(node.argumentValue(0), tokens)?.uppercaseSmallCaps((node.bool(1) ?? false))
}

@MainActor @inline(never)
private func value172(_ node: ViewNode, _ tokens: RenderContext) -> Font? {
    valueArgument_Font(node.argumentValue(0), tokens)?.weight((valueArgument_Font_Weight(node.argumentValue(1), tokens) ?? value_Font_Weight(0, tokens)))
}

@MainActor @inline(never)
private func value173(_ node: ViewNode, _ tokens: RenderContext) -> Font? {
    valueArgument_Font(node.argumentValue(0), tokens)?.width((valueArgument_Font_Width(node.argumentValue(1), tokens) ?? value_Font_Width(0, tokens)))
}

@MainActor @inline(never)
private func view175(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Form(content: { ChildViews(nodes: node.views(0), tokens: tokens) }))
}

@MainActor @inline(never)
private func view176(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Gauge(value: (node.double(0) ?? 0), in: (node.doubleRange(1) ?? 0...1), label: { ChildViews(nodes: node.views(2), tokens: tokens) }))
}

@MainActor @inline(never)
private func view177(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Gauge(value: (node.double(0) ?? 0), in: (node.doubleRange(1) ?? 0...1), label: { ChildViews(nodes: node.views(2), tokens: tokens) }, currentValueLabel: { ChildViews(nodes: node.views(3), tokens: tokens) }))
}

@MainActor @inline(never)
private func view178(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Gauge(value: (node.double(0) ?? 0), in: (node.doubleRange(1) ?? 0...1), label: { ChildViews(nodes: node.views(2), tokens: tokens) }, currentValueLabel: { ChildViews(nodes: node.views(3), tokens: tokens) }, markedValueLabels: { ChildViews(nodes: node.views(4), tokens: tokens) }))
}

@MainActor @inline(never)
private func view179(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Gauge(value: (node.double(0) ?? 0), in: (node.doubleRange(1) ?? 0...1), label: { ChildViews(nodes: node.views(2), tokens: tokens) }, currentValueLabel: { ChildViews(nodes: node.views(3), tokens: tokens) }, minimumValueLabel: { ChildViews(nodes: node.views(4), tokens: tokens) }, maximumValueLabel: { ChildViews(nodes: node.views(5), tokens: tokens) }))
}

@MainActor @inline(never)
private func view180(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Gauge(value: (node.double(0) ?? 0), in: (node.doubleRange(1) ?? 0...1), label: { ChildViews(nodes: node.views(2), tokens: tokens) }, currentValueLabel: { ChildViews(nodes: node.views(3), tokens: tokens) }, minimumValueLabel: { ChildViews(nodes: node.views(4), tokens: tokens) }, maximumValueLabel: { ChildViews(nodes: node.views(5), tokens: tokens) }, markedValueLabels: { ChildViews(nodes: node.views(6), tokens: tokens) }))
}

@MainActor @inline(never)
private func view181(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(GlassEffectContainer(spacing: node.cgFloat(0), content: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view182(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Grid(alignment: (valueArgument_Alignment(node.argumentValue(0), tokens) ?? .center), horizontalSpacing: node.cgFloat(1), verticalSpacing: node.cgFloat(2), content: { ChildViews(nodes: node.views(3), tokens: tokens) }))
}

@MainActor @inline(never)
private func view183(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(GridRow(alignment: valueArgument_VerticalAlignment(node.argumentValue(0), tokens), content: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view184(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Group(content: { ChildViews(nodes: node.views(0), tokens: tokens) }))
}

@MainActor @inline(never)
private func view187(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(GroupBox((node.key(0, tokens) ?? LocalizedStringKey("")), content: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view188(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(GroupBox((node.resource(0) ?? LocalizedStringResource(stringLiteral: "")), content: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view189(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(GroupBox((node.string(0) ?? ""), content: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view191(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(GroupBox(content: { ChildViews(nodes: node.views(0), tokens: tokens) }))
}

@MainActor @inline(never)
private func view192(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(GroupBox(content: { ChildViews(nodes: node.views(0), tokens: tokens) }, label: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view194(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(HStack(alignment: (valueArgument_VerticalAlignment(node.argumentValue(0), tokens) ?? .center), spacing: node.cgFloat(1), content: { ChildViews(nodes: node.views(2), tokens: tokens) }))
}

@MainActor @inline(never)
private func image195(_ node: ViewNode, _ tokens: RenderContext) -> Image {
    renderImage(node.view(0), tokens).allowedDynamicRange(valueArgument_Image_DynamicRange(node.argumentValue(1), tokens))
}

@MainActor @inline(never)
private func image196(_ node: ViewNode, _ tokens: RenderContext) -> Image {
    renderImage(node.view(0), tokens).antialiased((node.bool(1) ?? false))
}

@MainActor @inline(never)
private func image197(_ node: ViewNode, _ tokens: RenderContext) -> Image {
    Image((node.string(0) ?? ""))
}

@MainActor @inline(never)
private func image199(_ node: ViewNode, _ tokens: RenderContext) -> Image {
    Image((node.string(0) ?? ""), variableValue: node.double(1))
}

@MainActor @inline(never)
private func image205(_ node: ViewNode, _ tokens: RenderContext) -> Image {
    Image(decorative: (node.string(0) ?? ""))
}

@MainActor @inline(never)
private func image206(_ node: ViewNode, _ tokens: RenderContext) -> Image {
    Image(decorative: (node.string(0) ?? ""), variableValue: node.double(1))
}

@MainActor @inline(never)
private func image210(_ node: ViewNode, _ tokens: RenderContext) -> Image {
    Image(systemName: (node.string(0) ?? ""))
}

@MainActor @inline(never)
private func image211(_ node: ViewNode, _ tokens: RenderContext) -> Image {
    Image(systemName: (node.string(0) ?? ""), variableValue: node.double(1))
}

@MainActor @inline(never)
private func image212(_ node: ViewNode, _ tokens: RenderContext) -> Image {
    renderImage(node.view(0), tokens).interpolation((valueArgument_Image_Interpolation(node.argumentValue(1), tokens) ?? value_Image_Interpolation(0, tokens)))
}

@MainActor @inline(never)
private func image213(_ node: ViewNode, _ tokens: RenderContext) -> Image {
    renderImage(node.view(0), tokens).renderingMode(valueArgument_Image_TemplateRenderingMode(node.argumentValue(1), tokens))
}

@MainActor @inline(never)
private func image214(_ node: ViewNode, _ tokens: RenderContext) -> Image {
    renderImage(node.view(0), tokens).resizable(resizingMode: (valueArgument_Image_ResizingMode(node.argumentValue(2), tokens) ?? .stretch))
}

@MainActor @inline(never)
private func image215(_ node: ViewNode, _ tokens: RenderContext) -> Image {
    renderImage(node.view(0), tokens).symbolColorRenderingMode(valueArgument_SymbolColorRenderingMode(node.argumentValue(1), tokens))
}

@MainActor @inline(never)
private func image216(_ node: ViewNode, _ tokens: RenderContext) -> Image {
    renderImage(node.view(0), tokens).symbolRenderingMode(valueArgument_SymbolRenderingMode(node.argumentValue(1), tokens))
}

@MainActor @inline(never)
private func image217(_ node: ViewNode, _ tokens: RenderContext) -> Image {
    renderImage(node.view(0), tokens).symbolVariableValueMode(valueArgument_SymbolVariableValueMode(node.argumentValue(1), tokens))
}

@MainActor @inline(never)
private func view218(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    let shape = node.view(0)
    switch shape.api {
    case 43: return AnyView(shape43(shape, tokens).strokeBorder((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 44: return AnyView(shape44(shape, tokens).strokeBorder((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 45: return AnyView(shape45(shape, tokens).strokeBorder((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 46: return AnyView(shape46(shape, tokens).strokeBorder((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 91: return AnyView(shape91(shape, tokens).strokeBorder((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 92: return AnyView(shape92(shape, tokens).strokeBorder((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 122: return AnyView(shape122(shape, tokens).strokeBorder((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 123: return AnyView(shape123(shape, tokens).strokeBorder((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 146: return AnyView(shape146(shape, tokens).strokeBorder((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 147: return AnyView(shape147(shape, tokens).strokeBorder((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 342: return AnyView(shape342(shape, tokens).strokeBorder((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 343: return AnyView(shape343(shape, tokens).strokeBorder((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 354: return AnyView(shape354(shape, tokens).strokeBorder((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 356: return AnyView(shape356(shape, tokens).strokeBorder((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 510: if #available(macOS 27.0, iOS 27.0, *) { return AnyView(shape510(shape, tokens).strokeBorder((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true))) } else { return AnyView(EmptyView()) }
    case 533: return AnyView(shape533(shape, tokens).strokeBorder((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 535: return AnyView(shape535(shape, tokens).strokeBorder((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    default: return AnyView(EmptyView())
    }
}

@MainActor @inline(never)
private func view220(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    let shape = node.view(0)
    switch shape.api {
    case 43: return AnyView(shape43(shape, tokens).strokeBorder((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? AnyShapeStyle(.foreground)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 44: return AnyView(shape44(shape, tokens).strokeBorder((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? AnyShapeStyle(.foreground)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 45: return AnyView(shape45(shape, tokens).strokeBorder((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? AnyShapeStyle(.foreground)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 46: return AnyView(shape46(shape, tokens).strokeBorder((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? AnyShapeStyle(.foreground)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 91: return AnyView(shape91(shape, tokens).strokeBorder((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? AnyShapeStyle(.foreground)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 92: return AnyView(shape92(shape, tokens).strokeBorder((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? AnyShapeStyle(.foreground)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 122: return AnyView(shape122(shape, tokens).strokeBorder((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? AnyShapeStyle(.foreground)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 123: return AnyView(shape123(shape, tokens).strokeBorder((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? AnyShapeStyle(.foreground)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 146: return AnyView(shape146(shape, tokens).strokeBorder((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? AnyShapeStyle(.foreground)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 147: return AnyView(shape147(shape, tokens).strokeBorder((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? AnyShapeStyle(.foreground)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 342: return AnyView(shape342(shape, tokens).strokeBorder((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? AnyShapeStyle(.foreground)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 343: return AnyView(shape343(shape, tokens).strokeBorder((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? AnyShapeStyle(.foreground)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 354: return AnyView(shape354(shape, tokens).strokeBorder((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? AnyShapeStyle(.foreground)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 356: return AnyView(shape356(shape, tokens).strokeBorder((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? AnyShapeStyle(.foreground)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 510: if #available(macOS 27.0, iOS 27.0, *) { return AnyView(shape510(shape, tokens).strokeBorder((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? AnyShapeStyle(.foreground)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true))) } else { return AnyView(EmptyView()) }
    case 533: return AnyView(shape533(shape, tokens).strokeBorder((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? AnyShapeStyle(.foreground)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 535: return AnyView(shape535(shape, tokens).strokeBorder((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? AnyShapeStyle(.foreground)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    default: return AnyView(EmptyView())
    }
}

@MainActor @inline(never)
private func view222(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    let shape = node.view(0)
    switch shape.api {
    case 43: return AnyView(shape43(shape, tokens).strokeBorder(lineWidth: (node.cgFloat(1) ?? 1), antialiased: (node.bool(2) ?? true)))
    case 44: return AnyView(shape44(shape, tokens).strokeBorder(lineWidth: (node.cgFloat(1) ?? 1), antialiased: (node.bool(2) ?? true)))
    case 45: return AnyView(shape45(shape, tokens).strokeBorder(lineWidth: (node.cgFloat(1) ?? 1), antialiased: (node.bool(2) ?? true)))
    case 46: return AnyView(shape46(shape, tokens).strokeBorder(lineWidth: (node.cgFloat(1) ?? 1), antialiased: (node.bool(2) ?? true)))
    case 91: return AnyView(shape91(shape, tokens).strokeBorder(lineWidth: (node.cgFloat(1) ?? 1), antialiased: (node.bool(2) ?? true)))
    case 92: return AnyView(shape92(shape, tokens).strokeBorder(lineWidth: (node.cgFloat(1) ?? 1), antialiased: (node.bool(2) ?? true)))
    case 122: return AnyView(shape122(shape, tokens).strokeBorder(lineWidth: (node.cgFloat(1) ?? 1), antialiased: (node.bool(2) ?? true)))
    case 123: return AnyView(shape123(shape, tokens).strokeBorder(lineWidth: (node.cgFloat(1) ?? 1), antialiased: (node.bool(2) ?? true)))
    case 146: return AnyView(shape146(shape, tokens).strokeBorder(lineWidth: (node.cgFloat(1) ?? 1), antialiased: (node.bool(2) ?? true)))
    case 147: return AnyView(shape147(shape, tokens).strokeBorder(lineWidth: (node.cgFloat(1) ?? 1), antialiased: (node.bool(2) ?? true)))
    case 342: return AnyView(shape342(shape, tokens).strokeBorder(lineWidth: (node.cgFloat(1) ?? 1), antialiased: (node.bool(2) ?? true)))
    case 343: return AnyView(shape343(shape, tokens).strokeBorder(lineWidth: (node.cgFloat(1) ?? 1), antialiased: (node.bool(2) ?? true)))
    case 354: return AnyView(shape354(shape, tokens).strokeBorder(lineWidth: (node.cgFloat(1) ?? 1), antialiased: (node.bool(2) ?? true)))
    case 356: return AnyView(shape356(shape, tokens).strokeBorder(lineWidth: (node.cgFloat(1) ?? 1), antialiased: (node.bool(2) ?? true)))
    case 510: if #available(macOS 27.0, iOS 27.0, *) { return AnyView(shape510(shape, tokens).strokeBorder(lineWidth: (node.cgFloat(1) ?? 1), antialiased: (node.bool(2) ?? true))) } else { return AnyView(EmptyView()) }
    case 533: return AnyView(shape533(shape, tokens).strokeBorder(lineWidth: (node.cgFloat(1) ?? 1), antialiased: (node.bool(2) ?? true)))
    case 535: return AnyView(shape535(shape, tokens).strokeBorder(lineWidth: (node.cgFloat(1) ?? 1), antialiased: (node.bool(2) ?? true)))
    default: return AnyView(EmptyView())
    }
}

@MainActor @inline(never)
private func view224(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Label((node.key(0, tokens) ?? LocalizedStringKey("")), image: (node.string(1) ?? "")))
}

@MainActor @inline(never)
private func view226(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Label((node.key(0, tokens) ?? LocalizedStringKey("")), systemImage: (node.string(1) ?? "")))
}

@MainActor @inline(never)
private func view227(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Label((node.resource(0) ?? LocalizedStringResource(stringLiteral: "")), image: (node.string(1) ?? "")))
}

@MainActor @inline(never)
private func view229(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Label((node.resource(0) ?? LocalizedStringResource(stringLiteral: "")), systemImage: (node.string(1) ?? "")))
}

@MainActor @inline(never)
private func view230(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Label((node.string(0) ?? ""), image: (node.string(1) ?? "")))
}

@MainActor @inline(never)
private func view232(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Label((node.string(0) ?? ""), systemImage: (node.string(1) ?? "")))
}

@MainActor @inline(never)
private func view234(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Label(title: { ChildViews(nodes: node.views(0), tokens: tokens) }, icon: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view235(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(LabeledContent((node.key(0, tokens) ?? LocalizedStringKey("")), content: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view236(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(LabeledContent((node.key(0, tokens) ?? LocalizedStringKey("")), value: (node.string(1) ?? "")))
}

@MainActor @inline(never)
private func view238(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(LabeledContent((node.resource(0) ?? LocalizedStringResource(stringLiteral: "")), content: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view239(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(LabeledContent((node.resource(0) ?? LocalizedStringResource(stringLiteral: "")), value: (node.string(1) ?? "")))
}

@MainActor @inline(never)
private func view241(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(LabeledContent((node.string(0) ?? ""), content: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view242(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(LabeledContent((node.string(0) ?? ""), value: (node.string(1) ?? "")))
}

@MainActor @inline(never)
private func view245(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(LabeledContent(content: { ChildViews(nodes: node.views(0), tokens: tokens) }, label: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view246(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(LazyHStack(alignment: (valueArgument_VerticalAlignment(node.argumentValue(0), tokens) ?? .center), spacing: node.cgFloat(1), pinnedViews: (valueArgument_PinnedScrollableViews(node.argumentValue(2), tokens) ?? .init()), content: { ChildViews(nodes: node.views(3), tokens: tokens) }))
}

@MainActor @inline(never)
private func view247(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(LazyVStack(alignment: (valueArgument_HorizontalAlignment(node.argumentValue(0), tokens) ?? .center), spacing: node.cgFloat(1), pinnedViews: (valueArgument_PinnedScrollableViews(node.argumentValue(2), tokens) ?? .init()), content: { ChildViews(nodes: node.views(3), tokens: tokens) }))
}

@MainActor @inline(never)
private func chart248(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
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
private func chart249(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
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
private func view279(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(List(content: { ChildViews(nodes: node.views(0), tokens: tokens) }))
}

@MainActor @inline(never)
private func view282(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Menu((node.key(0, tokens) ?? LocalizedStringKey("")), content: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view288(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Menu((node.resource(0) ?? LocalizedStringResource(stringLiteral: "")), content: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view294(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Menu((node.string(0) ?? ""), content: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view299(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Menu(content: { ChildViews(nodes: node.views(0), tokens: tokens) }, label: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view301(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(MenuButton((node.key(0, tokens) ?? LocalizedStringKey("")), content: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view302(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(MenuButton((node.string(0) ?? ""), content: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view305(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(NavigationLink((node.key(0, tokens) ?? LocalizedStringKey("")), destination: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view307(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(NavigationLink((node.resource(0) ?? LocalizedStringResource(stringLiteral: "")), destination: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view310(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(NavigationLink((node.string(0) ?? ""), destination: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view313(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(NavigationLink(destination: { ChildViews(nodes: node.views(0), tokens: tokens) }, label: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view316(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(NavigationStack(root: { ChildViews(nodes: node.views(0), tokens: tokens) }))
}

@MainActor @inline(never)
private func view317(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Path())
}

@MainActor @inline(never)
private func chart323(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch (node.plottableKind(1)) {
    case (.string): return AnyChartContent(PointMark(x: node.cgFloat(0), y: node.plottable(1, as: String.self)))
    case (.int): return AnyChartContent(PointMark(x: node.cgFloat(0), y: node.plottable(1, as: Int.self)))
    default: return AnyChartContent(PointMark(x: node.cgFloat(0), y: node.plottable(1, as: Double.self)))
    }
}

@MainActor @inline(never)
private func chart324(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch (node.plottableKind(0)) {
    case (.string): return AnyChartContent(PointMark(x: node.plottable(0, as: String.self), y: node.cgFloat(1)))
    case (.int): return AnyChartContent(PointMark(x: node.plottable(0, as: Int.self), y: node.cgFloat(1)))
    default: return AnyChartContent(PointMark(x: node.plottable(0, as: Double.self), y: node.cgFloat(1)))
    }
}

@MainActor @inline(never)
private func chart325(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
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
private func view327(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(ProgressView())
}

@MainActor @inline(never)
private func view328(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(ProgressView((node.key(0, tokens) ?? LocalizedStringKey(""))))
}

@MainActor @inline(never)
private func view329(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(ProgressView((node.key(0, tokens) ?? LocalizedStringKey("")), value: node.double(1), total: (node.double(2) ?? 1.0)))
}

@MainActor @inline(never)
private func view330(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(ProgressView((node.resource(0) ?? LocalizedStringResource(stringLiteral: ""))))
}

@MainActor @inline(never)
private func view331(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(ProgressView((node.resource(0) ?? LocalizedStringResource(stringLiteral: "")), value: node.double(1), total: (node.double(2) ?? 1.0)))
}

@MainActor @inline(never)
private func view332(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(ProgressView((node.string(0) ?? "")))
}

@MainActor @inline(never)
private func view333(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(ProgressView((node.string(0) ?? ""), value: node.double(1), total: (node.double(2) ?? 1.0)))
}

@MainActor @inline(never)
private func view335(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(ProgressView(label: { ChildViews(nodes: node.views(0), tokens: tokens) }))
}

@MainActor @inline(never)
private func view339(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(ProgressView(value: node.double(0), total: (node.double(1) ?? 1.0)))
}

@MainActor @inline(never)
private func view340(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(ProgressView(value: node.double(0), total: (node.double(1) ?? 1.0), label: { ChildViews(nodes: node.views(2), tokens: tokens) }))
}

@MainActor @inline(never)
private func view341(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(ProgressView(value: node.double(0), total: (node.double(1) ?? 1.0), label: { ChildViews(nodes: node.views(2), tokens: tokens) }, currentValueLabel: { ChildViews(nodes: node.views(3), tokens: tokens) }))
}

@MainActor @inline(never)
private func view342(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Rectangle())
}

@MainActor @inline(never)
private func view343(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Rectangle.rect)
}

@MainActor @inline(never)
private func chart344(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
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
private func chart345(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch (node.plottableKind(0)) {
    case (.string): return AnyChartContent(RectangleMark(x: node.plottable(0, as: String.self), yStart: node.cgFloat(1), yEnd: node.cgFloat(2), width: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    case (.int): return AnyChartContent(RectangleMark(x: node.plottable(0, as: Int.self), yStart: node.cgFloat(1), yEnd: node.cgFloat(2), width: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    default: return AnyChartContent(RectangleMark(x: node.plottable(0, as: Double.self), yStart: node.cgFloat(1), yEnd: node.cgFloat(2), width: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    }
}

@MainActor @inline(never)
private func chart346(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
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
private func chart348(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch (node.plottableKind(2)) {
    case (.string): return AnyChartContent(RectangleMark(xStart: node.cgFloat(0), xEnd: node.cgFloat(1), y: node.plottable(2, as: String.self), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    case (.int): return AnyChartContent(RectangleMark(xStart: node.cgFloat(0), xEnd: node.cgFloat(1), y: node.plottable(2, as: Int.self), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    default: return AnyChartContent(RectangleMark(xStart: node.cgFloat(0), xEnd: node.cgFloat(1), y: node.plottable(2, as: Double.self), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    }
}

@MainActor @inline(never)
private func chart349(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    AnyChartContent(RectangleMark(xStart: node.cgFloat(0), xEnd: node.cgFloat(1), yStart: node.cgFloat(2), yEnd: node.cgFloat(3)))
}

@MainActor @inline(never)
private func chart350(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch (node.plottableKind(2)) {
    case (.string): return AnyChartContent(RectangleMark(xStart: node.cgFloat(0), xEnd: node.cgFloat(1), yStart: node.plottable(2, as: String.self), yEnd: node.plottable(3, as: String.self)))
    case (.int): return AnyChartContent(RectangleMark(xStart: node.cgFloat(0), xEnd: node.cgFloat(1), yStart: node.plottable(2, as: Int.self), yEnd: node.plottable(3, as: Int.self)))
    default: return AnyChartContent(RectangleMark(xStart: node.cgFloat(0), xEnd: node.cgFloat(1), yStart: node.plottable(2, as: Double.self), yEnd: node.plottable(3, as: Double.self)))
    }
}

@MainActor @inline(never)
private func chart351(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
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
private func chart352(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch (node.plottableKind(0)) {
    case (.string): return AnyChartContent(RectangleMark(xStart: node.plottable(0, as: String.self), xEnd: node.plottable(1, as: String.self), yStart: node.cgFloat(2), yEnd: node.cgFloat(3)))
    case (.int): return AnyChartContent(RectangleMark(xStart: node.plottable(0, as: Int.self), xEnd: node.plottable(1, as: Int.self), yStart: node.cgFloat(2), yEnd: node.cgFloat(3)))
    default: return AnyChartContent(RectangleMark(xStart: node.plottable(0, as: Double.self), xEnd: node.plottable(1, as: Double.self), yStart: node.cgFloat(2), yEnd: node.cgFloat(3)))
    }
}

@MainActor @inline(never)
private func chart353(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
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
private func view354(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(RoundedRectangle(cornerRadius: (node.cgFloat(0) ?? 0), style: (valueArgument_RoundedCornerStyle(node.argumentValue(1), tokens) ?? .continuous)))
}

@MainActor @inline(never)
private func view356(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(RoundedRectangle.rect(cornerRadius: (node.cgFloat(0) ?? 0), style: (valueArgument_RoundedCornerStyle(node.argumentValue(1), tokens) ?? .continuous)))
}

@MainActor @inline(never)
private func chart358(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch (node.plottableKind(1)) {
    case (.string): return AnyChartContent(RuleMark(x: node.cgFloat(0), yStart: node.plottable(1, as: String.self), yEnd: node.plottable(2, as: String.self)))
    case (.int): return AnyChartContent(RuleMark(x: node.cgFloat(0), yStart: node.plottable(1, as: Int.self), yEnd: node.plottable(2, as: Int.self)))
    default: return AnyChartContent(RuleMark(x: node.cgFloat(0), yStart: node.plottable(1, as: Double.self), yEnd: node.plottable(2, as: Double.self)))
    }
}

@MainActor @inline(never)
private func chart359(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch (node.plottableKind(0)) {
    case (.string): return AnyChartContent(RuleMark(x: node.plottable(0, as: String.self), yStart: node.cgFloat(1), yEnd: node.cgFloat(2)))
    case (.int): return AnyChartContent(RuleMark(x: node.plottable(0, as: Int.self), yStart: node.cgFloat(1), yEnd: node.cgFloat(2)))
    default: return AnyChartContent(RuleMark(x: node.plottable(0, as: Double.self), yStart: node.cgFloat(1), yEnd: node.cgFloat(2)))
    }
}

@MainActor @inline(never)
private func chart360(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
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
private func chart362(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch (node.plottableKind(2)) {
    case (.string): return AnyChartContent(RuleMark(xStart: node.cgFloat(0), xEnd: node.cgFloat(1), y: node.plottable(2, as: String.self)))
    case (.int): return AnyChartContent(RuleMark(xStart: node.cgFloat(0), xEnd: node.cgFloat(1), y: node.plottable(2, as: Int.self)))
    default: return AnyChartContent(RuleMark(xStart: node.cgFloat(0), xEnd: node.cgFloat(1), y: node.plottable(2, as: Double.self)))
    }
}

@MainActor @inline(never)
private func chart363(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch (node.plottableKind(0)) {
    case (.string): return AnyChartContent(RuleMark(xStart: node.plottable(0, as: String.self), xEnd: node.plottable(1, as: String.self), y: node.cgFloat(2)))
    case (.int): return AnyChartContent(RuleMark(xStart: node.plottable(0, as: Int.self), xEnd: node.plottable(1, as: Int.self), y: node.cgFloat(2)))
    default: return AnyChartContent(RuleMark(xStart: node.plottable(0, as: Double.self), xEnd: node.plottable(1, as: Double.self), y: node.cgFloat(2)))
    }
}

@MainActor @inline(never)
private func chart364(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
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
private func view365(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(ScrollView((valueArgument_Axis_Set(node.argumentValue(0), tokens) ?? .vertical), content: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view366(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(ScrollView((valueArgument_Axis_Set(node.argumentValue(0), tokens) ?? .vertical), showsIndicators: (node.bool(1) ?? true), content: { ChildViews(nodes: node.views(2), tokens: tokens) }))
}

@MainActor @inline(never)
private func view367(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Section((node.key(0, tokens) ?? LocalizedStringKey("")), content: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view369(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Section((node.resource(0) ?? LocalizedStringResource(stringLiteral: "")), content: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view371(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Section((node.string(0) ?? ""), content: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view373(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Section(content: { ChildViews(nodes: node.views(0), tokens: tokens) }))
}

@MainActor @inline(never)
private func view374(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Section(content: { ChildViews(nodes: node.views(0), tokens: tokens) }, footer: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view375(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Section(content: { ChildViews(nodes: node.views(0), tokens: tokens) }, header: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view376(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Section(content: { ChildViews(nodes: node.views(0), tokens: tokens) }, header: { ChildViews(nodes: node.views(1), tokens: tokens) }, footer: { ChildViews(nodes: node.views(2), tokens: tokens) }))
}

@MainActor @inline(never)
private func view381(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    let shape = node.view(0)
    switch shape.api {
    case 5: return AnyView(shape5(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens))))
    case 43: return AnyView(shape43(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens))))
    case 44: return AnyView(shape44(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens))))
    case 45: return AnyView(shape45(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens))))
    case 46: return AnyView(shape46(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens))))
    case 91: return AnyView(shape91(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens))))
    case 92: return AnyView(shape92(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens))))
    case 105: return AnyView(shape105(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens))))
    case 106: return AnyView(shape106(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens))))
    case 107: return AnyView(shape107(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens))))
    case 108: return AnyView(shape108(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens))))
    case 109: return AnyView(shape109(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens))))
    case 110: return AnyView(shape110(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens))))
    case 111: return AnyView(shape111(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens))))
    case 112: return AnyView(shape112(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens))))
    case 113: return AnyView(shape113(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens))))
    case 114: return AnyView(shape114(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens))))
    case 115: return AnyView(shape115(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens))))
    case 116: return AnyView(shape116(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens))))
    case 117: return AnyView(shape117(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens))))
    case 118: return AnyView(shape118(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens))))
    case 119: return AnyView(shape119(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens))))
    case 120: return AnyView(shape120(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens))))
    case 121: return AnyView(shape121(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens))))
    case 122: return AnyView(shape122(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens))))
    case 123: return AnyView(shape123(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens))))
    case 136: return AnyView(shape136(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens))))
    case 146: return AnyView(shape146(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens))))
    case 147: return AnyView(shape147(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens))))
    case 317: return AnyView(shape317(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens))))
    case 342: return AnyView(shape342(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens))))
    case 343: return AnyView(shape343(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens))))
    case 354: return AnyView(shape354(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens))))
    case 356: return AnyView(shape356(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens))))
    case 510: if #available(macOS 27.0, iOS 27.0, *) { return AnyView(shape510(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)))) } else { return AnyView(EmptyView()) }
    case 533: return AnyView(shape533(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens))))
    case 535: return AnyView(shape535(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens))))
    default: return AnyView(EmptyView())
    }
}

@MainActor @inline(never)
private func view382(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    let shape = node.view(0)
    switch shape.api {
    case 5: return AnyView(shape5(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? AnyShapeStyle(.foreground))))
    case 43: return AnyView(shape43(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? AnyShapeStyle(.foreground))))
    case 44: return AnyView(shape44(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? AnyShapeStyle(.foreground))))
    case 45: return AnyView(shape45(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? AnyShapeStyle(.foreground))))
    case 46: return AnyView(shape46(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? AnyShapeStyle(.foreground))))
    case 91: return AnyView(shape91(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? AnyShapeStyle(.foreground))))
    case 92: return AnyView(shape92(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? AnyShapeStyle(.foreground))))
    case 105: return AnyView(shape105(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? AnyShapeStyle(.foreground))))
    case 106: return AnyView(shape106(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? AnyShapeStyle(.foreground))))
    case 107: return AnyView(shape107(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? AnyShapeStyle(.foreground))))
    case 108: return AnyView(shape108(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? AnyShapeStyle(.foreground))))
    case 109: return AnyView(shape109(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? AnyShapeStyle(.foreground))))
    case 110: return AnyView(shape110(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? AnyShapeStyle(.foreground))))
    case 111: return AnyView(shape111(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? AnyShapeStyle(.foreground))))
    case 112: return AnyView(shape112(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? AnyShapeStyle(.foreground))))
    case 113: return AnyView(shape113(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? AnyShapeStyle(.foreground))))
    case 114: return AnyView(shape114(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? AnyShapeStyle(.foreground))))
    case 115: return AnyView(shape115(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? AnyShapeStyle(.foreground))))
    case 116: return AnyView(shape116(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? AnyShapeStyle(.foreground))))
    case 117: return AnyView(shape117(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? AnyShapeStyle(.foreground))))
    case 118: return AnyView(shape118(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? AnyShapeStyle(.foreground))))
    case 119: return AnyView(shape119(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? AnyShapeStyle(.foreground))))
    case 120: return AnyView(shape120(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? AnyShapeStyle(.foreground))))
    case 121: return AnyView(shape121(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? AnyShapeStyle(.foreground))))
    case 122: return AnyView(shape122(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? AnyShapeStyle(.foreground))))
    case 123: return AnyView(shape123(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? AnyShapeStyle(.foreground))))
    case 136: return AnyView(shape136(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? AnyShapeStyle(.foreground))))
    case 146: return AnyView(shape146(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? AnyShapeStyle(.foreground))))
    case 147: return AnyView(shape147(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? AnyShapeStyle(.foreground))))
    case 317: return AnyView(shape317(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? AnyShapeStyle(.foreground))))
    case 342: return AnyView(shape342(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? AnyShapeStyle(.foreground))))
    case 343: return AnyView(shape343(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? AnyShapeStyle(.foreground))))
    case 354: return AnyView(shape354(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? AnyShapeStyle(.foreground))))
    case 356: return AnyView(shape356(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? AnyShapeStyle(.foreground))))
    case 510: if #available(macOS 27.0, iOS 27.0, *) { return AnyView(shape510(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? AnyShapeStyle(.foreground)))) } else { return AnyView(EmptyView()) }
    case 533: return AnyView(shape533(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? AnyShapeStyle(.foreground))))
    case 535: return AnyView(shape535(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? AnyShapeStyle(.foreground))))
    default: return AnyView(EmptyView())
    }
}

@MainActor @inline(never)
private func view383(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    let shape = node.view(0)
    switch shape.api {
    case 5: return AnyView(shape5(shape, tokens).fill())
    case 43: return AnyView(shape43(shape, tokens).fill())
    case 44: return AnyView(shape44(shape, tokens).fill())
    case 45: return AnyView(shape45(shape, tokens).fill())
    case 46: return AnyView(shape46(shape, tokens).fill())
    case 91: return AnyView(shape91(shape, tokens).fill())
    case 92: return AnyView(shape92(shape, tokens).fill())
    case 105: return AnyView(shape105(shape, tokens).fill())
    case 106: return AnyView(shape106(shape, tokens).fill())
    case 107: return AnyView(shape107(shape, tokens).fill())
    case 108: return AnyView(shape108(shape, tokens).fill())
    case 109: return AnyView(shape109(shape, tokens).fill())
    case 110: return AnyView(shape110(shape, tokens).fill())
    case 111: return AnyView(shape111(shape, tokens).fill())
    case 112: return AnyView(shape112(shape, tokens).fill())
    case 113: return AnyView(shape113(shape, tokens).fill())
    case 114: return AnyView(shape114(shape, tokens).fill())
    case 115: return AnyView(shape115(shape, tokens).fill())
    case 116: return AnyView(shape116(shape, tokens).fill())
    case 117: return AnyView(shape117(shape, tokens).fill())
    case 118: return AnyView(shape118(shape, tokens).fill())
    case 119: return AnyView(shape119(shape, tokens).fill())
    case 120: return AnyView(shape120(shape, tokens).fill())
    case 121: return AnyView(shape121(shape, tokens).fill())
    case 122: return AnyView(shape122(shape, tokens).fill())
    case 123: return AnyView(shape123(shape, tokens).fill())
    case 136: return AnyView(shape136(shape, tokens).fill())
    case 146: return AnyView(shape146(shape, tokens).fill())
    case 147: return AnyView(shape147(shape, tokens).fill())
    case 317: return AnyView(shape317(shape, tokens).fill())
    case 342: return AnyView(shape342(shape, tokens).fill())
    case 343: return AnyView(shape343(shape, tokens).fill())
    case 354: return AnyView(shape354(shape, tokens).fill())
    case 356: return AnyView(shape356(shape, tokens).fill())
    case 510: if #available(macOS 27.0, iOS 27.0, *) { return AnyView(shape510(shape, tokens).fill()) } else { return AnyView(EmptyView()) }
    case 533: return AnyView(shape533(shape, tokens).fill())
    case 535: return AnyView(shape535(shape, tokens).fill())
    default: return AnyView(EmptyView())
    }
}

@MainActor @inline(never)
private func view384(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    let shape = node.view(0)
    switch shape.api {
    case 5: return AnyView(shape5(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1)))
    case 43: return AnyView(shape43(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1)))
    case 44: return AnyView(shape44(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1)))
    case 45: return AnyView(shape45(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1)))
    case 46: return AnyView(shape46(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1)))
    case 91: return AnyView(shape91(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1)))
    case 92: return AnyView(shape92(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1)))
    case 105: return AnyView(shape105(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1)))
    case 106: return AnyView(shape106(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1)))
    case 107: return AnyView(shape107(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1)))
    case 108: return AnyView(shape108(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1)))
    case 109: return AnyView(shape109(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1)))
    case 110: return AnyView(shape110(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1)))
    case 111: return AnyView(shape111(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1)))
    case 112: return AnyView(shape112(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1)))
    case 113: return AnyView(shape113(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1)))
    case 114: return AnyView(shape114(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1)))
    case 115: return AnyView(shape115(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1)))
    case 116: return AnyView(shape116(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1)))
    case 117: return AnyView(shape117(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1)))
    case 118: return AnyView(shape118(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1)))
    case 119: return AnyView(shape119(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1)))
    case 120: return AnyView(shape120(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1)))
    case 121: return AnyView(shape121(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1)))
    case 122: return AnyView(shape122(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1)))
    case 123: return AnyView(shape123(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1)))
    case 136: return AnyView(shape136(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1)))
    case 146: return AnyView(shape146(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1)))
    case 147: return AnyView(shape147(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1)))
    case 317: return AnyView(shape317(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1)))
    case 342: return AnyView(shape342(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1)))
    case 343: return AnyView(shape343(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1)))
    case 354: return AnyView(shape354(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1)))
    case 356: return AnyView(shape356(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1)))
    case 510: if #available(macOS 27.0, iOS 27.0, *) { return AnyView(shape510(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1))) } else { return AnyView(EmptyView()) }
    case 533: return AnyView(shape533(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1)))
    case 535: return AnyView(shape535(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1)))
    default: return AnyView(EmptyView())
    }
}

@MainActor @inline(never)
private func view385(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    let shape = node.view(0)
    switch shape.api {
    case 5: return AnyView(shape5(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 43: return AnyView(shape43(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 44: return AnyView(shape44(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 45: return AnyView(shape45(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 46: return AnyView(shape46(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 91: return AnyView(shape91(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 92: return AnyView(shape92(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 105: return AnyView(shape105(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 106: return AnyView(shape106(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 107: return AnyView(shape107(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 108: return AnyView(shape108(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 109: return AnyView(shape109(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 110: return AnyView(shape110(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 111: return AnyView(shape111(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 112: return AnyView(shape112(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 113: return AnyView(shape113(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 114: return AnyView(shape114(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 115: return AnyView(shape115(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 116: return AnyView(shape116(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 117: return AnyView(shape117(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 118: return AnyView(shape118(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 119: return AnyView(shape119(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 120: return AnyView(shape120(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 121: return AnyView(shape121(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 122: return AnyView(shape122(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 123: return AnyView(shape123(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 136: return AnyView(shape136(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 146: return AnyView(shape146(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 147: return AnyView(shape147(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 317: return AnyView(shape317(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 342: return AnyView(shape342(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 343: return AnyView(shape343(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 354: return AnyView(shape354(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 356: return AnyView(shape356(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 510: if #available(macOS 27.0, iOS 27.0, *) { return AnyView(shape510(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true))) } else { return AnyView(EmptyView()) }
    case 533: return AnyView(shape533(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 535: return AnyView(shape535(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    default: return AnyView(EmptyView())
    }
}

@MainActor @inline(never)
private func view388(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Slider(value: (tokens.doubleBinding(node, 0) ?? Binding.constant(0.0)), in: (node.doubleRange(1) ?? 0...1), label: { ChildViews(nodes: node.views(2), tokens: tokens) }, minimumValueLabel: { ChildViews(nodes: node.views(3), tokens: tokens) }, maximumValueLabel: { ChildViews(nodes: node.views(4), tokens: tokens) }))
}

@MainActor @inline(never)
private func view389(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Slider(value: (tokens.doubleBinding(node, 0) ?? Binding.constant(0.0)), in: (node.doubleRange(1) ?? 0...1), label: { ChildViews(nodes: node.views(2), tokens: tokens) }))
}

@MainActor @inline(never)
private func view390(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Slider(value: (tokens.doubleBinding(node, 0) ?? Binding.constant(0.0)), in: (node.doubleRange(1) ?? 0...1)))
}

@MainActor @inline(never)
private func view391(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Slider(value: (tokens.doubleBinding(node, 0) ?? Binding.constant(0.0)), in: (node.doubleRange(1) ?? 0...1), label: { ChildViews(nodes: node.views(3), tokens: tokens) }))
}

@MainActor @inline(never)
private func view393(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Spacer(minLength: node.cgFloat(0)))
}

@MainActor @inline(never)
private func view395(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Stepper((node.key(0, tokens) ?? LocalizedStringKey("")), value: (tokens.doubleBinding(node, 1) ?? Binding.constant(0.0)), in: (node.doubleRange(2) ?? 0.0...1.0), step: (node.double(3) ?? 1)))
}

@MainActor @inline(never)
private func view396(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Stepper((node.key(0, tokens) ?? LocalizedStringKey("")), value: (tokens.doubleBinding(node, 1) ?? Binding.constant(0.0)), step: (node.double(2) ?? 1)))
}

@MainActor @inline(never)
private func view397(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Stepper((node.key(0, tokens) ?? LocalizedStringKey("")), value: (tokens.intBinding(node, 1) ?? Binding.constant(0)), in: (node.intRange(2) ?? 0...1), step: (node.int(3) ?? 1)))
}

@MainActor @inline(never)
private func view398(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Stepper((node.key(0, tokens) ?? LocalizedStringKey("")), value: (tokens.intBinding(node, 1) ?? Binding.constant(0)), step: (node.int(2) ?? 1)))
}

@MainActor @inline(never)
private func view402(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Stepper((node.resource(0) ?? LocalizedStringResource(stringLiteral: "")), value: (tokens.doubleBinding(node, 1) ?? Binding.constant(0.0)), in: (node.doubleRange(2) ?? 0.0...1.0), step: (node.double(3) ?? 1)))
}

@MainActor @inline(never)
private func view403(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Stepper((node.resource(0) ?? LocalizedStringResource(stringLiteral: "")), value: (tokens.doubleBinding(node, 1) ?? Binding.constant(0.0)), step: (node.double(2) ?? 1)))
}

@MainActor @inline(never)
private func view404(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Stepper((node.resource(0) ?? LocalizedStringResource(stringLiteral: "")), value: (tokens.intBinding(node, 1) ?? Binding.constant(0)), in: (node.intRange(2) ?? 0...1), step: (node.int(3) ?? 1)))
}

@MainActor @inline(never)
private func view405(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Stepper((node.resource(0) ?? LocalizedStringResource(stringLiteral: "")), value: (tokens.intBinding(node, 1) ?? Binding.constant(0)), step: (node.int(2) ?? 1)))
}

@MainActor @inline(never)
private func view409(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Stepper((node.string(0) ?? ""), value: (tokens.doubleBinding(node, 1) ?? Binding.constant(0.0)), in: (node.doubleRange(2) ?? 0.0...1.0), step: (node.double(3) ?? 1)))
}

@MainActor @inline(never)
private func view410(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Stepper((node.string(0) ?? ""), value: (tokens.doubleBinding(node, 1) ?? Binding.constant(0.0)), step: (node.double(2) ?? 1)))
}

@MainActor @inline(never)
private func view411(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Stepper((node.string(0) ?? ""), value: (tokens.intBinding(node, 1) ?? Binding.constant(0)), in: (node.intRange(2) ?? 0...1), step: (node.int(3) ?? 1)))
}

@MainActor @inline(never)
private func view412(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Stepper((node.string(0) ?? ""), value: (tokens.intBinding(node, 1) ?? Binding.constant(0)), step: (node.int(2) ?? 1)))
}

@MainActor @inline(never)
private func view417(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Stepper(value: (tokens.doubleBinding(node, 0) ?? Binding.constant(0.0)), in: (node.doubleRange(1) ?? 0.0...1.0), step: (node.double(2) ?? 1), label: { ChildViews(nodes: node.views(3), tokens: tokens) }))
}

@MainActor @inline(never)
private func view418(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Stepper(value: (tokens.doubleBinding(node, 0) ?? Binding.constant(0.0)), in: (node.doubleRange(1) ?? 0.0...1.0), step: (node.double(2) ?? 1), label: { ChildViews(nodes: node.views(4), tokens: tokens) }))
}

@MainActor @inline(never)
private func view419(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Stepper(value: (tokens.doubleBinding(node, 0) ?? Binding.constant(0.0)), step: (node.double(1) ?? 1), label: { ChildViews(nodes: node.views(2), tokens: tokens) }))
}

@MainActor @inline(never)
private func view420(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Stepper(value: (tokens.doubleBinding(node, 0) ?? Binding.constant(0.0)), step: (node.double(1) ?? 1), label: { ChildViews(nodes: node.views(3), tokens: tokens) }))
}

@MainActor @inline(never)
private func view421(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Stepper(value: (tokens.intBinding(node, 0) ?? Binding.constant(0)), in: (node.intRange(1) ?? 0...1), step: (node.int(2) ?? 1), label: { ChildViews(nodes: node.views(3), tokens: tokens) }))
}

@MainActor @inline(never)
private func view422(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Stepper(value: (tokens.intBinding(node, 0) ?? Binding.constant(0)), in: (node.intRange(1) ?? 0...1), step: (node.int(2) ?? 1), label: { ChildViews(nodes: node.views(4), tokens: tokens) }))
}

@MainActor @inline(never)
private func view423(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Stepper(value: (tokens.intBinding(node, 0) ?? Binding.constant(0)), step: (node.int(1) ?? 1), label: { ChildViews(nodes: node.views(2), tokens: tokens) }))
}

@MainActor @inline(never)
private func view424(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Stepper(value: (tokens.intBinding(node, 0) ?? Binding.constant(0)), step: (node.int(1) ?? 1), label: { ChildViews(nodes: node.views(3), tokens: tokens) }))
}

@MainActor @inline(never)
private func text427(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).accessibilityHeading((valueArgument_AccessibilityHeadingLevel(node.argumentValue(1), tokens) ?? value_AccessibilityHeadingLevel(0, tokens)))
}

@MainActor @inline(never)
private func text428(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).accessibilityLabel((node.key(1, tokens) ?? LocalizedStringKey("")))
}

@MainActor @inline(never)
private func text429(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).accessibilityLabel((node.resource(1) ?? LocalizedStringResource(stringLiteral: "")))
}

@MainActor @inline(never)
private func text430(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).accessibilityLabel((node.string(1) ?? ""))
}

@MainActor @inline(never)
private func text432(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).accessibilityTextContentType((valueArgument_AccessibilityTextContentType(node.argumentValue(1), tokens) ?? value_AccessibilityTextContentType(0, tokens)))
}

@MainActor @inline(never)
private func text433(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).baselineOffset((node.cgFloat(1) ?? 0))
}

@MainActor @inline(never)
private func text434(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).bold()
}

@MainActor @inline(never)
private func text435(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).bold((node.bool(1) ?? false))
}

@MainActor @inline(never)
private func text436(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).font(valueArgument_Font(node.argumentValue(1), tokens))
}

@MainActor @inline(never)
private func text437(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).fontDesign(valueArgument_Font_Design(node.argumentValue(1), tokens))
}

@MainActor @inline(never)
private func text438(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).fontWeight(valueArgument_Font_Weight(node.argumentValue(1), tokens))
}

@MainActor @inline(never)
private func text439(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).fontWidth(valueArgument_Font_Width(node.argumentValue(1), tokens))
}

@MainActor @inline(never)
private func text440(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).foregroundColor(valueArgument_Color(node.argumentValue(1), tokens))
}

@MainActor @inline(never)
private func text441(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).foregroundStyle((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)))
}

@MainActor @inline(never)
private func text442(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    Text((node.key(0, tokens) ?? LocalizedStringKey("")), tableName: node.string(1))
}

@MainActor @inline(never)
private func text443(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    Text((node.resource(0) ?? LocalizedStringResource(stringLiteral: "")))
}

@MainActor @inline(never)
private func text444(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    Text((node.string(0) ?? ""))
}

@MainActor @inline(never)
private func text451(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    Text(verbatim: (node.string(0) ?? ""))
}

@MainActor @inline(never)
private func text452(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).italic()
}

@MainActor @inline(never)
private func text453(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).italic((node.bool(1) ?? false))
}

@MainActor @inline(never)
private func text454(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).kerning((node.cgFloat(1) ?? 0))
}

@MainActor @inline(never)
private func text455(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).monospaced((node.bool(1) ?? true))
}

@MainActor @inline(never)
private func text456(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).monospacedDigit()
}

@MainActor @inline(never)
private func text457(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).speechAdjustedPitch((node.double(1) ?? 0))
}

@MainActor @inline(never)
private func text458(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).speechAlwaysIncludesPunctuation((node.bool(1) ?? true))
}

@MainActor @inline(never)
private func text459(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).speechAnnouncementsQueued((node.bool(1) ?? true))
}

@MainActor @inline(never)
private func text460(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).speechSpellsOutCharacters((node.bool(1) ?? true))
}

@MainActor @inline(never)
private func text461(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).strikethrough((node.bool(1) ?? true), color: valueArgument_Color(node.argumentValue(2), tokens))
}

@MainActor @inline(never)
private func text462(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).strikethrough((node.bool(1) ?? true), pattern: (valueArgument_Text_LineStyle_Pattern(node.argumentValue(2), tokens) ?? value_Text_LineStyle_Pattern(0, tokens)), color: valueArgument_Color(node.argumentValue(3), tokens))
}

@MainActor @inline(never)
private func text463(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).textScale((valueArgument_Text_Scale(node.argumentValue(1), tokens) ?? value_Text_Scale(0, tokens)), isEnabled: (node.bool(2) ?? true))
}

@MainActor @inline(never)
private func text464(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).tracking((node.cgFloat(1) ?? 0))
}

@MainActor @inline(never)
private func text466(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).typesettingLanguage((valueArgument_TypesettingLanguage(node.argumentValue(1), tokens) ?? value_TypesettingLanguage(0, tokens)), isEnabled: (node.bool(2) ?? true))
}

@MainActor @inline(never)
private func text467(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).underline((node.bool(1) ?? true), color: valueArgument_Color(node.argumentValue(2), tokens))
}

@MainActor @inline(never)
private func text468(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).underline((node.bool(1) ?? true), pattern: (valueArgument_Text_LineStyle_Pattern(node.argumentValue(2), tokens) ?? value_Text_LineStyle_Pattern(0, tokens)), color: valueArgument_Color(node.argumentValue(3), tokens))
}

@MainActor @inline(never)
private func view469(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(TextField((node.key(0, tokens) ?? LocalizedStringKey("")), text: (tokens.stringBinding(node, 1) ?? Binding.constant(""))))
}

@MainActor @inline(never)
private func view470(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(TextField((node.key(0, tokens) ?? LocalizedStringKey("")), text: (tokens.stringBinding(node, 1) ?? Binding.constant("")), axis: (valueArgument_Axis(node.argumentValue(2), tokens) ?? value_Axis(0, tokens))))
}

@MainActor @inline(never)
private func view483(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(TextField((node.resource(0) ?? LocalizedStringResource(stringLiteral: "")), text: (tokens.stringBinding(node, 1) ?? Binding.constant(""))))
}

@MainActor @inline(never)
private func view484(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(TextField((node.resource(0) ?? LocalizedStringResource(stringLiteral: "")), text: (tokens.stringBinding(node, 1) ?? Binding.constant("")), axis: (valueArgument_Axis(node.argumentValue(2), tokens) ?? value_Axis(0, tokens))))
}

@MainActor @inline(never)
private func view491(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(TextField((node.string(0) ?? ""), text: (tokens.stringBinding(node, 1) ?? Binding.constant(""))))
}

@MainActor @inline(never)
private func view492(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(TextField((node.string(0) ?? ""), text: (tokens.stringBinding(node, 1) ?? Binding.constant("")), axis: (valueArgument_Axis(node.argumentValue(2), tokens) ?? value_Axis(0, tokens))))
}

@MainActor @inline(never)
private func view505(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(TextField(text: (tokens.stringBinding(node, 0) ?? Binding.constant("")), axis: (valueArgument_Axis(node.argumentValue(2), tokens) ?? value_Axis(0, tokens)), label: { ChildViews(nodes: node.views(3), tokens: tokens) }))
}

@MainActor @inline(never)
private func view506(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(TextField(text: (tokens.stringBinding(node, 0) ?? Binding.constant("")), label: { ChildViews(nodes: node.views(2), tokens: tokens) }))
}

@available(macOS 27.0, iOS 27.0, *)
@MainActor @inline(never)
private func view510(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(TextInputBorderShape.textInputBorder)
}

@MainActor @inline(never)
private func view513(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Toggle((node.key(0, tokens) ?? LocalizedStringKey("")), isOn: (tokens.boolBinding(node, 1) ?? Binding.constant(false))))
}

@MainActor @inline(never)
private func view519(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Toggle((node.resource(0) ?? LocalizedStringResource(stringLiteral: "")), isOn: (tokens.boolBinding(node, 1) ?? Binding.constant(false))))
}

@MainActor @inline(never)
private func view525(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Toggle((node.string(0) ?? ""), isOn: (tokens.boolBinding(node, 1) ?? Binding.constant(false))))
}

@MainActor @inline(never)
private func view530(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Toggle(isOn: (tokens.boolBinding(node, 0) ?? Binding.constant(false)), label: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view533(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(UnevenRoundedRectangle(topLeadingRadius: (node.cgFloat(0) ?? 0), bottomLeadingRadius: (node.cgFloat(1) ?? 0), bottomTrailingRadius: (node.cgFloat(2) ?? 0), topTrailingRadius: (node.cgFloat(3) ?? 0), style: (valueArgument_RoundedCornerStyle(node.argumentValue(4), tokens) ?? .continuous)))
}

@MainActor @inline(never)
private func view535(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(UnevenRoundedRectangle.rect(topLeadingRadius: (node.cgFloat(0) ?? 0), bottomLeadingRadius: (node.cgFloat(1) ?? 0), bottomTrailingRadius: (node.cgFloat(2) ?? 0), topTrailingRadius: (node.cgFloat(3) ?? 0), style: (valueArgument_RoundedCornerStyle(node.argumentValue(4), tokens) ?? .continuous)))
}

@MainActor @inline(never)
private func view536(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(VStack(alignment: (valueArgument_HorizontalAlignment(node.argumentValue(0), tokens) ?? .center), spacing: node.cgFloat(1), content: { ChildViews(nodes: node.views(2), tokens: tokens) }))
}

@MainActor @inline(never)
private func view537(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).accentColor(valueArgument_Color(node.argumentValue(1), tokens)))
}

@MainActor @inline(never)
private func view538(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).accessibilityActions({ ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view539(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).accessibilityActions(category: (valueArgument_AccessibilityActionCategory(node.argumentValue(1), tokens) ?? value_AccessibilityActionCategory(0, tokens)), { ChildViews(nodes: node.views(2), tokens: tokens) }))
}

@MainActor @inline(never)
private func view540(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).accessibilityChildren(children: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view541(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).accessibilityElement(children: (valueArgument_AccessibilityChildBehavior(node.argumentValue(1), tokens) ?? .ignore)))
}

@MainActor @inline(never)
private func view542(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).accessibilityIgnoresInvertColors((node.bool(1) ?? true)))
}

@MainActor @inline(never)
private func view543(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).accessibilityRepresentation(representation: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view544(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).accessibilityShowsLargeContentViewer())
}

@MainActor @inline(never)
private func view545(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).accessibilityShowsLargeContentViewer({ ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view546(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).allowedDynamicRange(valueArgument_Image_DynamicRange(node.argumentValue(1), tokens)))
}

@MainActor @inline(never)
private func view547(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).allowsHitTesting((node.bool(1) ?? false)))
}

@MainActor @inline(never)
private func view548(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).allowsTightening((node.bool(1) ?? false)))
}

@MainActor @inline(never)
private func view549(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).alternatingRowBackgrounds((valueArgument_AlternatingRowBackgroundBehavior(node.argumentValue(1), tokens) ?? .enabled)))
}

@MainActor @inline(never)
private func view550(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).animation(valueArgument_Animation(node.argumentValue(1), tokens)))
}

@MainActor @inline(never)
private func view553(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).aspectRatio(node.cgFloat(1), contentMode: (valueArgument_ContentMode(node.argumentValue(2), tokens) ?? value_ContentMode(0, tokens))))
}

@MainActor @inline(never)
private func view556(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).assistiveAccessNavigationIcon(systemImage: (node.string(1) ?? "")))
}

@MainActor @inline(never)
private func view557(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).autocorrectionDisabled((node.bool(1) ?? true)))
}

@MainActor @inline(never)
private func view558(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).background((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), ignoresSafeAreaEdges: (valueArgument_Edge_Set(node.argumentValue(2), tokens) ?? .all)))
}

@MainActor @inline(never)
private func view559(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    let shape = node.view(2)
    switch shape.api {
    case 43:
        let concreteShape = shape43(shape, tokens)
        return AnyView(renderView(node.view(0), tokens).background((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), in: concreteShape))
    case 44:
        let concreteShape = shape44(shape, tokens)
        return AnyView(renderView(node.view(0), tokens).background((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), in: concreteShape))
    case 45:
        let concreteShape = shape45(shape, tokens)
        return AnyView(renderView(node.view(0), tokens).background((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), in: concreteShape))
    case 46:
        let concreteShape = shape46(shape, tokens)
        return AnyView(renderView(node.view(0), tokens).background((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), in: concreteShape))
    case 91:
        let concreteShape = shape91(shape, tokens)
        return AnyView(renderView(node.view(0), tokens).background((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), in: concreteShape))
    case 92:
        let concreteShape = shape92(shape, tokens)
        return AnyView(renderView(node.view(0), tokens).background((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), in: concreteShape))
    case 122:
        let concreteShape = shape122(shape, tokens)
        return AnyView(renderView(node.view(0), tokens).background((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), in: concreteShape))
    case 123:
        let concreteShape = shape123(shape, tokens)
        return AnyView(renderView(node.view(0), tokens).background((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), in: concreteShape))
    case 146:
        let concreteShape = shape146(shape, tokens)
        return AnyView(renderView(node.view(0), tokens).background((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), in: concreteShape))
    case 147:
        let concreteShape = shape147(shape, tokens)
        return AnyView(renderView(node.view(0), tokens).background((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), in: concreteShape))
    case 342:
        let concreteShape = shape342(shape, tokens)
        return AnyView(renderView(node.view(0), tokens).background((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), in: concreteShape))
    case 343:
        let concreteShape = shape343(shape, tokens)
        return AnyView(renderView(node.view(0), tokens).background((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), in: concreteShape))
    case 354:
        let concreteShape = shape354(shape, tokens)
        return AnyView(renderView(node.view(0), tokens).background((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), in: concreteShape))
    case 356:
        let concreteShape = shape356(shape, tokens)
        return AnyView(renderView(node.view(0), tokens).background((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), in: concreteShape))
    case 510:
        guard #available(macOS 27.0, iOS 27.0, *) else { return AnyView(EmptyView()) }
        let concreteShape = shape510(shape, tokens)
        return AnyView(renderView(node.view(0), tokens).background((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), in: concreteShape))
    case 533:
        let concreteShape = shape533(shape, tokens)
        return AnyView(renderView(node.view(0), tokens).background((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), in: concreteShape))
    case 535:
        let concreteShape = shape535(shape, tokens)
        return AnyView(renderView(node.view(0), tokens).background((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), in: concreteShape))
    default: return AnyView(EmptyView())
    }
}

@MainActor @inline(never)
private func view560(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).background((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), in: shapeArgument(node.view(2), tokens)))
}

@MainActor @inline(never)
private func view561(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).background(renderView(node.view(1), tokens), alignment: (valueArgument_Alignment(node.argumentValue(2), tokens) ?? .center)))
}

@MainActor @inline(never)
private func view562(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).background(alignment: (valueArgument_Alignment(node.argumentValue(1), tokens) ?? .center), content: { ChildViews(nodes: node.views(2), tokens: tokens) }))
}

@MainActor @inline(never)
private func view563(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).background(ignoresSafeAreaEdges: (valueArgument_Edge_Set(node.argumentValue(1), tokens) ?? .all)))
}

@MainActor @inline(never)
private func view564(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    let shape = node.view(1)
    switch shape.api {
    case 43:
        let concreteShape = shape43(shape, tokens)
        return AnyView(renderView(node.view(0), tokens).background(in: concreteShape))
    case 44:
        let concreteShape = shape44(shape, tokens)
        return AnyView(renderView(node.view(0), tokens).background(in: concreteShape))
    case 45:
        let concreteShape = shape45(shape, tokens)
        return AnyView(renderView(node.view(0), tokens).background(in: concreteShape))
    case 46:
        let concreteShape = shape46(shape, tokens)
        return AnyView(renderView(node.view(0), tokens).background(in: concreteShape))
    case 91:
        let concreteShape = shape91(shape, tokens)
        return AnyView(renderView(node.view(0), tokens).background(in: concreteShape))
    case 92:
        let concreteShape = shape92(shape, tokens)
        return AnyView(renderView(node.view(0), tokens).background(in: concreteShape))
    case 122:
        let concreteShape = shape122(shape, tokens)
        return AnyView(renderView(node.view(0), tokens).background(in: concreteShape))
    case 123:
        let concreteShape = shape123(shape, tokens)
        return AnyView(renderView(node.view(0), tokens).background(in: concreteShape))
    case 146:
        let concreteShape = shape146(shape, tokens)
        return AnyView(renderView(node.view(0), tokens).background(in: concreteShape))
    case 147:
        let concreteShape = shape147(shape, tokens)
        return AnyView(renderView(node.view(0), tokens).background(in: concreteShape))
    case 342:
        let concreteShape = shape342(shape, tokens)
        return AnyView(renderView(node.view(0), tokens).background(in: concreteShape))
    case 343:
        let concreteShape = shape343(shape, tokens)
        return AnyView(renderView(node.view(0), tokens).background(in: concreteShape))
    case 354:
        let concreteShape = shape354(shape, tokens)
        return AnyView(renderView(node.view(0), tokens).background(in: concreteShape))
    case 356:
        let concreteShape = shape356(shape, tokens)
        return AnyView(renderView(node.view(0), tokens).background(in: concreteShape))
    case 510:
        guard #available(macOS 27.0, iOS 27.0, *) else { return AnyView(EmptyView()) }
        let concreteShape = shape510(shape, tokens)
        return AnyView(renderView(node.view(0), tokens).background(in: concreteShape))
    case 533:
        let concreteShape = shape533(shape, tokens)
        return AnyView(renderView(node.view(0), tokens).background(in: concreteShape))
    case 535:
        let concreteShape = shape535(shape, tokens)
        return AnyView(renderView(node.view(0), tokens).background(in: concreteShape))
    default: return AnyView(EmptyView())
    }
}

@MainActor @inline(never)
private func view565(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).background(in: shapeArgument(node.view(1), tokens)))
}

@MainActor @inline(never)
private func view566(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).backgroundExtensionEffect())
}

@MainActor @inline(never)
private func view567(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).backgroundExtensionEffect(isEnabled: (node.bool(1) ?? false)))
}

@MainActor @inline(never)
private func view568(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).backgroundStyle((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens))))
}

@MainActor @inline(never)
private func view569(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).badge((node.int(1) ?? 0)))
}

@MainActor @inline(never)
private func view570(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).badge(node.key(1, tokens)))
}

@MainActor @inline(never)
private func view571(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).badge(node.resource(1)))
}

@MainActor @inline(never)
private func view572(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).badge(node.string(1)))
}

@MainActor @inline(never)
private func view574(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).badgeProminence((valueArgument_BadgeProminence(node.argumentValue(1), tokens) ?? value_BadgeProminence(0, tokens))))
}

@MainActor @inline(never)
private func view575(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).baselineOffset((node.cgFloat(1) ?? 0)))
}

@MainActor @inline(never)
private func view576(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).blendMode((valueArgument_BlendMode(node.argumentValue(1), tokens) ?? value_BlendMode(0, tokens))))
}

@MainActor @inline(never)
private func view577(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).blur(radius: (node.cgFloat(1) ?? 0), opaque: (node.bool(2) ?? false)))
}

@MainActor @inline(never)
private func view578(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).bold((node.bool(1) ?? true)))
}

@MainActor @inline(never)
private func view579(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).border((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), width: (node.cgFloat(2) ?? 1)))
}

@MainActor @inline(never)
private func view580(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).brightness((node.double(1) ?? 0)))
}

@MainActor @inline(never)
private func view581(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).buttonBorderShape((valueArgument_ButtonBorderShape(node.argumentValue(1), tokens) ?? value_ButtonBorderShape(0, tokens))))
}

@MainActor @inline(never)
private func view582(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).buttonRepeatBehavior((valueArgument_ButtonRepeatBehavior(node.argumentValue(1), tokens) ?? value_ButtonRepeatBehavior(0, tokens))))
}

@MainActor @inline(never)
private func view583(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).buttonSizing((valueArgument_ButtonSizing(node.argumentValue(1), tokens) ?? value_ButtonSizing(0, tokens))))
}

@MainActor @inline(never)
private func view584(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    switch node.int(1) ?? 0 {
    case 1: return AnyView(renderView(node.view(0), tokens).buttonStyle(.accessoryBarAction))
    case 2: return AnyView(renderView(node.view(0), tokens).buttonStyle(.automatic))
    case 3: return AnyView(renderView(node.view(0), tokens).buttonStyle(.bordered))
    case 4: return AnyView(renderView(node.view(0), tokens).buttonStyle(.borderedProminent))
    case 5: return AnyView(renderView(node.view(0), tokens).buttonStyle(.borderless))
    case 6: return AnyView(renderView(node.view(0), tokens).buttonStyle(.glass))
    case 7: return AnyView(renderView(node.view(0), tokens).buttonStyle(.glassProminent))
    case 8: return AnyView(renderView(node.view(0), tokens).buttonStyle(.link))
    case 9: return AnyView(renderView(node.view(0), tokens).buttonStyle(.plain))
    default: return AnyView(renderView(node.view(0), tokens).buttonStyle(.accessoryBar))
    }
}

@MainActor @inline(never)
private func view585(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).chart3DCameraProjection((valueArgument_Chart3DCameraProjection(node.argumentValue(1), tokens) ?? .automatic)))
}

@MainActor @inline(never)
private func view587(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).chart3DPose((valueArgument_Chart3DPose(node.argumentValue(1), tokens) ?? value_Chart3DPose(0, tokens))))
}

@MainActor @inline(never)
private func view588(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).chartLegend((valueArgument_Visibility(node.argumentValue(1), tokens) ?? value_Visibility(0, tokens))))
}

@MainActor @inline(never)
private func view589(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).chartLegend(position: (valueArgument_AnnotationPosition(node.argumentValue(1), tokens) ?? .automatic), alignment: valueArgument_Alignment(node.argumentValue(2), tokens), spacing: node.cgFloat(3)))
}

@MainActor @inline(never)
private func view590(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).chartLegend(position: (valueArgument_AnnotationPosition(node.argumentValue(1), tokens) ?? .automatic), alignment: valueArgument_Alignment(node.argumentValue(2), tokens), spacing: node.cgFloat(3), content: { ChildViews(nodes: node.views(4), tokens: tokens) }))
}

@MainActor @inline(never)
private func view591(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).chartScrollableAxes((valueArgument_Axis_Set(node.argumentValue(1), tokens) ?? value_Axis_Set(0, tokens))))
}

@MainActor @inline(never)
private func view592(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).chartXAxis((valueArgument_Visibility(node.argumentValue(1), tokens) ?? value_Visibility(0, tokens))))
}

@MainActor @inline(never)
private func view594(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).chartXAxisLabel((node.key(1, tokens) ?? LocalizedStringKey("")), position: (valueArgument_AnnotationPosition(node.argumentValue(2), tokens) ?? .automatic), alignment: valueArgument_Alignment(node.argumentValue(3), tokens), spacing: node.cgFloat(4)))
}

@MainActor @inline(never)
private func view595(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).chartXAxisLabel((node.resource(1) ?? LocalizedStringResource(stringLiteral: "")), position: (valueArgument_AnnotationPosition(node.argumentValue(2), tokens) ?? .automatic), alignment: valueArgument_Alignment(node.argumentValue(3), tokens), spacing: node.cgFloat(4)))
}

@MainActor @inline(never)
private func view596(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).chartXAxisLabel((node.string(1) ?? ""), position: (valueArgument_AnnotationPosition(node.argumentValue(2), tokens) ?? .automatic), alignment: valueArgument_Alignment(node.argumentValue(3), tokens), spacing: node.cgFloat(4)))
}

@MainActor @inline(never)
private func view597(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).chartXAxisLabel(position: (valueArgument_AnnotationPosition(node.argumentValue(1), tokens) ?? .automatic), alignment: valueArgument_Alignment(node.argumentValue(2), tokens), spacing: node.cgFloat(3), content: { ChildViews(nodes: node.views(4), tokens: tokens) }))
}

@MainActor @inline(never)
private func view598(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).chartYAxis((valueArgument_Visibility(node.argumentValue(1), tokens) ?? value_Visibility(0, tokens))))
}

@MainActor @inline(never)
private func view600(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).chartYAxisLabel((node.key(1, tokens) ?? LocalizedStringKey("")), position: (valueArgument_AnnotationPosition(node.argumentValue(2), tokens) ?? .automatic), alignment: valueArgument_Alignment(node.argumentValue(3), tokens), spacing: node.cgFloat(4)))
}

@MainActor @inline(never)
private func view601(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).chartYAxisLabel((node.resource(1) ?? LocalizedStringResource(stringLiteral: "")), position: (valueArgument_AnnotationPosition(node.argumentValue(2), tokens) ?? .automatic), alignment: valueArgument_Alignment(node.argumentValue(3), tokens), spacing: node.cgFloat(4)))
}

@MainActor @inline(never)
private func view602(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).chartYAxisLabel((node.string(1) ?? ""), position: (valueArgument_AnnotationPosition(node.argumentValue(2), tokens) ?? .automatic), alignment: valueArgument_Alignment(node.argumentValue(3), tokens), spacing: node.cgFloat(4)))
}

@MainActor @inline(never)
private func view603(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).chartYAxisLabel(position: (valueArgument_AnnotationPosition(node.argumentValue(1), tokens) ?? .automatic), alignment: valueArgument_Alignment(node.argumentValue(2), tokens), spacing: node.cgFloat(3), content: { ChildViews(nodes: node.views(4), tokens: tokens) }))
}

@MainActor @inline(never)
private func view604(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).chartZAxis((valueArgument_Visibility(node.argumentValue(1), tokens) ?? value_Visibility(0, tokens))))
}

@MainActor @inline(never)
private func view606(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).chartZAxisLabel((node.key(1, tokens) ?? LocalizedStringKey("")), position: (valueArgument_AnnotationPosition(node.argumentValue(2), tokens) ?? .automatic), alignment: valueArgument_Alignment(node.argumentValue(3), tokens), spacing: node.cgFloat(4)))
}

@MainActor @inline(never)
private func view607(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).chartZAxisLabel((node.resource(1) ?? LocalizedStringResource(stringLiteral: "")), position: (valueArgument_AnnotationPosition(node.argumentValue(2), tokens) ?? .automatic), alignment: valueArgument_Alignment(node.argumentValue(3), tokens), spacing: node.cgFloat(4)))
}

@MainActor @inline(never)
private func view609(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).clipShape(shapeArgument(node.view(1), tokens)))
}

@MainActor @inline(never)
private func view610(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).clipped(antialiased: (node.bool(1) ?? false)))
}

@MainActor @inline(never)
private func view611(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).colorInvert())
}

@MainActor @inline(never)
private func view612(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).colorMultiply((valueArgument_Color(node.argumentValue(1), tokens) ?? value_Color(0, tokens))))
}

@MainActor @inline(never)
private func view613(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).colorScheme((valueArgument_ColorScheme(node.argumentValue(1), tokens) ?? value_ColorScheme(0, tokens))))
}

@MainActor @inline(never)
private func view614(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).compositingGroup())
}

@MainActor @inline(never)
private func view615(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).containerCornerOffset((valueArgument_Edge_Set(node.argumentValue(1), tokens) ?? value_Edge_Set(0, tokens)), sizeToFit: (node.bool(2) ?? false)))
}

@MainActor @inline(never)
private func view616(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    let shape = node.view(1)
    switch shape.api {
    case 43:
        let concreteShape = shape43(shape, tokens)
        return AnyView(renderView(node.view(0), tokens).containerShape(concreteShape))
    case 44:
        let concreteShape = shape44(shape, tokens)
        return AnyView(renderView(node.view(0), tokens).containerShape(concreteShape))
    case 45:
        let concreteShape = shape45(shape, tokens)
        return AnyView(renderView(node.view(0), tokens).containerShape(concreteShape))
    case 46:
        let concreteShape = shape46(shape, tokens)
        return AnyView(renderView(node.view(0), tokens).containerShape(concreteShape))
    case 91:
        let concreteShape = shape91(shape, tokens)
        return AnyView(renderView(node.view(0), tokens).containerShape(concreteShape))
    case 92:
        let concreteShape = shape92(shape, tokens)
        return AnyView(renderView(node.view(0), tokens).containerShape(concreteShape))
    case 122:
        let concreteShape = shape122(shape, tokens)
        return AnyView(renderView(node.view(0), tokens).containerShape(concreteShape))
    case 123:
        let concreteShape = shape123(shape, tokens)
        return AnyView(renderView(node.view(0), tokens).containerShape(concreteShape))
    case 146:
        let concreteShape = shape146(shape, tokens)
        return AnyView(renderView(node.view(0), tokens).containerShape(concreteShape))
    case 147:
        let concreteShape = shape147(shape, tokens)
        return AnyView(renderView(node.view(0), tokens).containerShape(concreteShape))
    case 342:
        let concreteShape = shape342(shape, tokens)
        return AnyView(renderView(node.view(0), tokens).containerShape(concreteShape))
    case 343:
        let concreteShape = shape343(shape, tokens)
        return AnyView(renderView(node.view(0), tokens).containerShape(concreteShape))
    case 354:
        let concreteShape = shape354(shape, tokens)
        return AnyView(renderView(node.view(0), tokens).containerShape(concreteShape))
    case 356:
        let concreteShape = shape356(shape, tokens)
        return AnyView(renderView(node.view(0), tokens).containerShape(concreteShape))
    case 510:
        guard #available(macOS 27.0, iOS 27.0, *) else { return AnyView(EmptyView()) }
        let concreteShape = shape510(shape, tokens)
        return AnyView(renderView(node.view(0), tokens).containerShape(concreteShape))
    case 533:
        let concreteShape = shape533(shape, tokens)
        return AnyView(renderView(node.view(0), tokens).containerShape(concreteShape))
    case 535:
        let concreteShape = shape535(shape, tokens)
        return AnyView(renderView(node.view(0), tokens).containerShape(concreteShape))
    default: return AnyView(EmptyView())
    }
}

@MainActor @inline(never)
private func view617(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).contentMargins((node.cgFloat(1) ?? 0), for: (valueArgument_ContentMarginPlacement(node.argumentValue(2), tokens) ?? .automatic)))
}

@MainActor @inline(never)
private func view618(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).contentMargins((valueArgument_Edge_Set(node.argumentValue(1), tokens) ?? .all), node.cgFloat(2), for: (valueArgument_ContentMarginPlacement(node.argumentValue(3), tokens) ?? .automatic)))
}

@available(macOS 27.1, iOS 27.1, *)
@MainActor @inline(never)
private func view620(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).contentMargins(for: (valueArgument_ContentMarginGuide(node.argumentValue(1), tokens) ?? value_ContentMarginGuide(0, tokens)), edges: (valueArgument_Edge_Set(node.argumentValue(2), tokens) ?? .all), alignment: valueArgument_Alignment(node.argumentValue(3), tokens)))
}

@MainActor @inline(never)
private func view621(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).contentShape(shapeArgument(node.view(1), tokens), eoFill: (node.bool(2) ?? false)))
}

@MainActor @inline(never)
private func view622(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).contentShape((valueArgument_ContentShapeKinds(node.argumentValue(1), tokens) ?? value_ContentShapeKinds(0, tokens)), shapeArgument(node.view(2), tokens), eoFill: (node.bool(3) ?? false)))
}

@MainActor @inline(never)
private func view623(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).contentTransition((valueArgument_ContentTransition(node.argumentValue(1), tokens) ?? value_ContentTransition(0, tokens))))
}

@MainActor @inline(never)
private func view626(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).contextMenu(menuItems: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view627(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).contextMenu(menuItems: { ChildViews(nodes: node.views(1), tokens: tokens) }, preview: { ChildViews(nodes: node.views(2), tokens: tokens) }))
}

@MainActor @inline(never)
private func view628(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).contrast((node.double(1) ?? 0)))
}

@MainActor @inline(never)
private func view629(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    switch node.int(1) ?? 0 {
    case 1: return AnyView(renderView(node.view(0), tokens).controlGroupStyle(.compactMenu))
    case 2: return AnyView(renderView(node.view(0), tokens).controlGroupStyle(.menu))
    case 3: return AnyView(renderView(node.view(0), tokens).controlGroupStyle(.navigation))
    case 4: return AnyView(renderView(node.view(0), tokens).controlGroupStyle(.palette))
    default: return AnyView(renderView(node.view(0), tokens).controlGroupStyle(.automatic))
    }
}

@MainActor @inline(never)
private func view631(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).controlSize((valueArgument_ControlSize(node.argumentValue(1), tokens) ?? value_ControlSize(0, tokens))))
}

@MainActor @inline(never)
private func view632(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).cornerRadius((node.cgFloat(1) ?? 0), antialiased: (node.bool(2) ?? true)))
}

@MainActor @inline(never)
private func view633(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    switch node.int(1) ?? 0 {
    case 1: return AnyView(renderView(node.view(0), tokens).datePickerStyle(.compact))
    case 2: return AnyView(renderView(node.view(0), tokens).datePickerStyle(.field))
    case 3: return AnyView(renderView(node.view(0), tokens).datePickerStyle(.graphical))
    case 4: return AnyView(renderView(node.view(0), tokens).datePickerStyle(.stepperField))
    default: return AnyView(renderView(node.view(0), tokens).datePickerStyle(.automatic))
    }
}

@MainActor @inline(never)
private func view634(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).defaultScrollAnchor(valueArgument_UnitPoint(node.argumentValue(1), tokens)))
}

@MainActor @inline(never)
private func view635(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).defaultScrollAnchor(valueArgument_UnitPoint(node.argumentValue(1), tokens), for: (valueArgument_ScrollAnchorRole(node.argumentValue(2), tokens) ?? value_ScrollAnchorRole(0, tokens))))
}

@MainActor @inline(never)
private func view636(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).deleteDisabled((node.bool(1) ?? false)))
}

@MainActor @inline(never)
private func view637(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).dialogSeverity((valueArgument_DialogSeverity(node.argumentValue(1), tokens) ?? value_DialogSeverity(0, tokens))))
}

@MainActor @inline(never)
private func view638(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).disableAutocorrection(node.bool(1)))
}

@MainActor @inline(never)
private func view639(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).disabled((node.bool(1) ?? false)))
}

@MainActor @inline(never)
private func view640(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    switch node.int(1) ?? 0 {
    default: return AnyView(renderView(node.view(0), tokens).disclosureGroupStyle(.automatic))
    }
}

@MainActor @inline(never)
private func view641(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).dragPreviewsFormation((valueArgument_DragDropPreviewsFormation(node.argumentValue(1), tokens) ?? value_DragDropPreviewsFormation(0, tokens))))
}

@MainActor @inline(never)
private func view642(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).drawingGroup(opaque: (node.bool(1) ?? false), colorMode: (valueArgument_ColorRenderingMode(node.argumentValue(2), tokens) ?? .nonLinear)))
}

@MainActor @inline(never)
private func view643(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).dropPreviewsFormation((valueArgument_DragDropPreviewsFormation(node.argumentValue(1), tokens) ?? value_DragDropPreviewsFormation(0, tokens))))
}

@MainActor @inline(never)
private func view645(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).dynamicTypeSize((valueArgument_DynamicTypeSize(node.argumentValue(1), tokens) ?? value_DynamicTypeSize(0, tokens))))
}

@MainActor @inline(never)
private func view646(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).edgesIgnoringSafeArea((valueArgument_Edge_Set(node.argumentValue(1), tokens) ?? value_Edge_Set(0, tokens))))
}

@MainActor @inline(never)
private func view647(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).fileDialogBrowserOptions((valueArgument_FileDialogBrowserOptions(node.argumentValue(1), tokens) ?? value_FileDialogBrowserOptions(0, tokens))))
}

@MainActor @inline(never)
private func view648(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).fileDialogConfirmationLabel((node.key(1, tokens) ?? LocalizedStringKey(""))))
}

@MainActor @inline(never)
private func view649(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).fileDialogConfirmationLabel((node.resource(1) ?? LocalizedStringResource(stringLiteral: ""))))
}

@MainActor @inline(never)
private func view650(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).fileDialogConfirmationLabel((node.string(1) ?? "")))
}

@MainActor @inline(never)
private func view652(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).fileDialogCustomizationID((node.string(1) ?? "")))
}

@MainActor @inline(never)
private func view653(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).fileDialogImportsUnresolvedAliases((node.bool(1) ?? false)))
}

@MainActor @inline(never)
private func view654(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).fileDialogMessage((node.key(1, tokens) ?? LocalizedStringKey(""))))
}

@MainActor @inline(never)
private func view655(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).fileDialogMessage((node.resource(1) ?? LocalizedStringResource(stringLiteral: ""))))
}

@MainActor @inline(never)
private func view656(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).fileDialogMessage((node.string(1) ?? "")))
}

@MainActor @inline(never)
private func view658(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).fileExporterFilenameLabel((node.key(1, tokens) ?? LocalizedStringKey(""))))
}

@MainActor @inline(never)
private func view659(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).fileExporterFilenameLabel((node.resource(1) ?? LocalizedStringResource(stringLiteral: ""))))
}

@MainActor @inline(never)
private func view660(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).fileExporterFilenameLabel((node.string(1) ?? "")))
}

@MainActor @inline(never)
private func view662(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).findDisabled((node.bool(1) ?? true)))
}

@MainActor @inline(never)
private func view663(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).fixedSize())
}

@MainActor @inline(never)
private func view664(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).fixedSize(horizontal: (node.bool(1) ?? false), vertical: (node.bool(2) ?? false)))
}

@MainActor @inline(never)
private func view665(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).flipsForRightToLeftLayoutDirection((node.bool(1) ?? false)))
}

@MainActor @inline(never)
private func view666(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).focusEffectDisabled((node.bool(1) ?? true)))
}

@MainActor @inline(never)
private func view667(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).focusSection())
}

@MainActor @inline(never)
private func view668(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).focusable((node.bool(1) ?? true)))
}

@MainActor @inline(never)
private func view669(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).focusable((node.bool(1) ?? true), interactions: (valueArgument_FocusInteractions(node.argumentValue(2), tokens) ?? value_FocusInteractions(0, tokens))))
}

@MainActor @inline(never)
private func view670(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).font(valueArgument_Font(node.argumentValue(1), tokens)))
}

@MainActor @inline(never)
private func view671(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).fontDesign(valueArgument_Font_Design(node.argumentValue(1), tokens)))
}

@MainActor @inline(never)
private func view672(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).fontWeight(valueArgument_Font_Weight(node.argumentValue(1), tokens)))
}

@MainActor @inline(never)
private func view673(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).fontWidth(valueArgument_Font_Width(node.argumentValue(1), tokens)))
}

@MainActor @inline(never)
private func view674(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).foregroundColor(valueArgument_Color(node.argumentValue(1), tokens)))
}

@MainActor @inline(never)
private func view675(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).foregroundStyle((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens))))
}

@MainActor @inline(never)
private func view676(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).foregroundStyle((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), (valueArgument_AnyShapeStyleValue(node.argumentValue(2), tokens) ?? value_AnyShapeStyleValue(0, tokens))))
}

@MainActor @inline(never)
private func view677(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).foregroundStyle((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), (valueArgument_AnyShapeStyleValue(node.argumentValue(2), tokens) ?? value_AnyShapeStyleValue(0, tokens)), (valueArgument_AnyShapeStyleValue(node.argumentValue(3), tokens) ?? value_AnyShapeStyleValue(0, tokens))))
}

@MainActor @inline(never)
private func view678(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    switch node.int(1) ?? 0 {
    case 1: return AnyView(renderView(node.view(0), tokens).formStyle(.columns))
    default: return AnyView(renderView(node.view(0), tokens).formStyle(.automatic))
    }
}

@MainActor @inline(never)
private func view679(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).frame(minWidth: node.cgFloat(1), idealWidth: node.cgFloat(2), maxWidth: node.cgFloat(3), minHeight: node.cgFloat(4), idealHeight: node.cgFloat(5), maxHeight: node.cgFloat(6), alignment: (valueArgument_Alignment(node.argumentValue(7), tokens) ?? .center)))
}

@MainActor @inline(never)
private func view680(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).frame(width: node.cgFloat(1), height: node.cgFloat(2), alignment: (valueArgument_Alignment(node.argumentValue(3), tokens) ?? .center)))
}

@MainActor @inline(never)
private func view681(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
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
private func view682(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).geometryGroup())
}

@MainActor @inline(never)
private func view683(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).glassEffect((valueArgument_Glass(node.argumentValue(1), tokens) ?? .regular), in: shapeArgument(node.view(2), tokens)))
}

@MainActor @inline(never)
private func view684(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).glassEffectTransition((valueArgument_GlassEffectTransition(node.argumentValue(1), tokens) ?? value_GlassEffectTransition(0, tokens))))
}

@MainActor @inline(never)
private func view685(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).grayscale((node.double(1) ?? 0)))
}

@MainActor @inline(never)
private func view686(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).gridCellAnchor((valueArgument_UnitPoint(node.argumentValue(1), tokens) ?? value_UnitPoint(0, tokens))))
}

@MainActor @inline(never)
private func view687(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).gridCellUnsizedAxes((valueArgument_Axis_Set(node.argumentValue(1), tokens) ?? value_Axis_Set(0, tokens))))
}

@MainActor @inline(never)
private func view688(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).gridColumnAlignment((valueArgument_HorizontalAlignment(node.argumentValue(1), tokens) ?? value_HorizontalAlignment(0, tokens))))
}

@MainActor @inline(never)
private func view689(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    switch node.int(1) ?? 0 {
    default: return AnyView(renderView(node.view(0), tokens).groupBoxStyle(.automatic))
    }
}

@MainActor @inline(never)
private func view690(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).headerProminence((valueArgument_Prominence(node.argumentValue(1), tokens) ?? value_Prominence(0, tokens))))
}

@MainActor @inline(never)
private func view691(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).help((node.key(1, tokens) ?? LocalizedStringKey(""))))
}

@MainActor @inline(never)
private func view692(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).help((node.resource(1) ?? LocalizedStringResource(stringLiteral: ""))))
}

@MainActor @inline(never)
private func view693(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).help((node.string(1) ?? "")))
}

@MainActor @inline(never)
private func view695(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).hidden())
}

@MainActor @inline(never)
private func view696(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).horizontalRadioGroupLayout())
}

@MainActor @inline(never)
private func view697(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).hueRotation((valueArgument_Angle(node.argumentValue(1), tokens) ?? value_Angle(0, tokens))))
}

@MainActor @inline(never)
private func view698(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).ignoresSafeArea((valueArgument_SafeAreaRegions(node.argumentValue(1), tokens) ?? .all), edges: (valueArgument_Edge_Set(node.argumentValue(2), tokens) ?? .all)))
}

@available(macOS 27.0, iOS 27.0, *)
@MainActor @inline(never)
private func view699(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).ignoresSafeArea((valueArgument_SafeAreaRegions(node.argumentValue(1), tokens) ?? .all), edges: (valueArgument_Edge_Set(node.argumentValue(2), tokens) ?? .all), alignment: valueArgument_Alignment(node.argumentValue(3), tokens)))
}

@MainActor @inline(never)
private func view700(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).imageScale((valueArgument_Image_Scale(node.argumentValue(1), tokens) ?? value_Image_Scale(0, tokens))))
}

@MainActor @inline(never)
private func view701(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).inspectorColumnWidth((node.cgFloat(1) ?? 0)))
}

@MainActor @inline(never)
private func view702(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).inspectorColumnWidth(min: node.cgFloat(1), ideal: (node.cgFloat(2) ?? 0), max: node.cgFloat(3)))
}

@MainActor @inline(never)
private func view703(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).interactionActivityTrackingTag((node.string(1) ?? "")))
}

@MainActor @inline(never)
private func view704(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).invalidatableContent((node.bool(1) ?? true)))
}

@MainActor @inline(never)
private func view705(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).italic((node.bool(1) ?? true)))
}

@MainActor @inline(never)
private func view706(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).kerning((node.cgFloat(1) ?? 0)))
}

@MainActor @inline(never)
private func view707(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).labelIconToTitleSpacing((node.cgFloat(1) ?? 0)))
}

@MainActor @inline(never)
private func view708(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).labelReservedIconWidth((node.cgFloat(1) ?? 0)))
}

@MainActor @inline(never)
private func view709(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    switch node.int(1) ?? 0 {
    case 1: return AnyView(renderView(node.view(0), tokens).labelStyle(.iconOnly))
    case 2: return AnyView(renderView(node.view(0), tokens).labelStyle(.titleAndIcon))
    case 3: return AnyView(renderView(node.view(0), tokens).labelStyle(.titleOnly))
    default: return AnyView(renderView(node.view(0), tokens).labelStyle(.automatic))
    }
}

@MainActor @inline(never)
private func view710(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    switch node.int(1) ?? 0 {
    default: return AnyView(renderView(node.view(0), tokens).labeledContentStyle(.automatic))
    }
}

@MainActor @inline(never)
private func view711(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).labelsHidden())
}

@MainActor @inline(never)
private func view712(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).labelsVisibility((valueArgument_Visibility(node.argumentValue(1), tokens) ?? value_Visibility(0, tokens))))
}

@MainActor @inline(never)
private func view713(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).layoutDirectionBehavior((valueArgument_LayoutDirectionBehavior(node.argumentValue(1), tokens) ?? value_LayoutDirectionBehavior(0, tokens))))
}

@MainActor @inline(never)
private func view714(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).layoutPriority((node.double(1) ?? 0)))
}

@MainActor @inline(never)
private func view715(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).lineLimit(node.int(1)))
}

@MainActor @inline(never)
private func view717(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).lineSpacing((node.cgFloat(1) ?? 0)))
}

@MainActor @inline(never)
private func view718(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).listItemTint(valueArgument_Color(node.argumentValue(1), tokens)))
}

@MainActor @inline(never)
private func view719(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).listItemTint(valueArgument_ListItemTint(node.argumentValue(1), tokens)))
}

@MainActor @inline(never)
private func view721(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).listRowInsets((valueArgument_Edge_Set(node.argumentValue(1), tokens) ?? .all), node.cgFloat(2)))
}

@MainActor @inline(never)
private func view722(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).listRowSeparator((valueArgument_Visibility(node.argumentValue(1), tokens) ?? value_Visibility(0, tokens)), edges: (valueArgument_VerticalEdge_Set(node.argumentValue(2), tokens) ?? .all)))
}

@MainActor @inline(never)
private func view723(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).listRowSeparatorTint(valueArgument_Color(node.argumentValue(1), tokens), edges: (valueArgument_VerticalEdge_Set(node.argumentValue(2), tokens) ?? .all)))
}

@MainActor @inline(never)
private func view724(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).listSectionSeparator((valueArgument_Visibility(node.argumentValue(1), tokens) ?? value_Visibility(0, tokens)), edges: (valueArgument_VerticalEdge_Set(node.argumentValue(2), tokens) ?? .all)))
}

@MainActor @inline(never)
private func view725(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).listSectionSeparatorTint(valueArgument_Color(node.argumentValue(1), tokens), edges: (valueArgument_VerticalEdge_Set(node.argumentValue(2), tokens) ?? .all)))
}

@MainActor @inline(never)
private func view726(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    switch node.int(1) ?? 0 {
    case 1: return AnyView(renderView(node.view(0), tokens).listStyle(.bordered))
    case 2: return AnyView(renderView(node.view(0), tokens).listStyle(.inset))
    case 3: return AnyView(renderView(node.view(0), tokens).listStyle(.plain))
    case 4: return AnyView(renderView(node.view(0), tokens).listStyle(.sidebar))
    default: return AnyView(renderView(node.view(0), tokens).listStyle(.automatic))
    }
}

@MainActor @inline(never)
private func view727(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).luminanceToAlpha())
}

@MainActor @inline(never)
private func view728(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).mask(renderView(node.view(1), tokens)))
}

@MainActor @inline(never)
private func view729(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).mask(alignment: (valueArgument_Alignment(node.argumentValue(1), tokens) ?? .center), { ChildViews(nodes: node.views(2), tokens: tokens) }))
}

@MainActor @inline(never)
private func view730(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).materialActiveAppearance((valueArgument_MaterialActiveAppearance(node.argumentValue(1), tokens) ?? value_MaterialActiveAppearance(0, tokens))))
}

@MainActor @inline(never)
private func view731(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).menuActionDismissBehavior((valueArgument_MenuActionDismissBehavior(node.argumentValue(1), tokens) ?? value_MenuActionDismissBehavior(0, tokens))))
}

@MainActor @inline(never)
private func view732(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).menuIndicator((valueArgument_Visibility(node.argumentValue(1), tokens) ?? value_Visibility(0, tokens))))
}

@MainActor @inline(never)
private func view733(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).menuOrder((valueArgument_MenuOrder(node.argumentValue(1), tokens) ?? value_MenuOrder(0, tokens))))
}

@MainActor @inline(never)
private func view734(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    switch node.int(1) ?? 0 {
    case 1: return AnyView(renderView(node.view(0), tokens).menuStyle(.borderedButton))
    case 2: return AnyView(renderView(node.view(0), tokens).menuStyle(.borderlessButton))
    case 3: return AnyView(renderView(node.view(0), tokens).menuStyle(.button))
    default: return AnyView(renderView(node.view(0), tokens).menuStyle(.automatic))
    }
}

@MainActor @inline(never)
private func view735(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).minimumScaleFactor((node.cgFloat(1) ?? 0)))
}

@MainActor @inline(never)
private func view736(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).modifierKeyAlternate((valueArgument_EventModifiers(node.argumentValue(1), tokens) ?? value_EventModifiers(0, tokens)), { ChildViews(nodes: node.views(2), tokens: tokens) }))
}

@MainActor @inline(never)
private func view737(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).monospaced((node.bool(1) ?? true)))
}

@MainActor @inline(never)
private func view738(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).monospacedDigit())
}

@MainActor @inline(never)
private func view739(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).moveDisabled((node.bool(1) ?? false)))
}

@MainActor @inline(never)
private func view740(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).multilineTextAlignment((valueArgument_TextAlignment(node.argumentValue(1), tokens) ?? value_TextAlignment(0, tokens))))
}

@MainActor @inline(never)
private func view741(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).multilineTextAlignment(strategy: (valueArgument_Text_AlignmentStrategy(node.argumentValue(1), tokens) ?? value_Text_AlignmentStrategy(0, tokens))))
}

@MainActor @inline(never)
private func view742(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).navigationLinkIndicatorVisibility((valueArgument_Visibility(node.argumentValue(1), tokens) ?? value_Visibility(0, tokens))))
}

@MainActor @inline(never)
private func view743(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).navigationSplitViewColumnWidth((node.cgFloat(1) ?? 0)))
}

@MainActor @inline(never)
private func view744(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).navigationSplitViewColumnWidth(min: node.cgFloat(1), ideal: (node.cgFloat(2) ?? 0), max: node.cgFloat(3)))
}

@MainActor @inline(never)
private func view745(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    switch node.int(1) ?? 0 {
    case 1: return AnyView(renderView(node.view(0), tokens).navigationSplitViewStyle(.balanced))
    case 2: return AnyView(renderView(node.view(0), tokens).navigationSplitViewStyle(.prominentDetail))
    default: return AnyView(renderView(node.view(0), tokens).navigationSplitViewStyle(.automatic))
    }
}

@MainActor @inline(never)
private func view746(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    switch node.int(1) ?? 0 {
    case 1: return AnyView(renderView(node.view(0), tokens).navigationViewStyle(.columns))
    default: return AnyView(renderView(node.view(0), tokens).navigationViewStyle(.automatic))
    }
}

@MainActor @inline(never)
private func view748(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).offset(x: (node.cgFloat(1) ?? 0), y: (node.cgFloat(2) ?? 0)))
}

@MainActor @inline(never)
private func view749(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).onAppear())
}

@MainActor @inline(never)
private func view750(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).onDisappear())
}

@MainActor @inline(never)
private func view751(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).opacity((node.double(1) ?? 0)))
}

@MainActor @inline(never)
private func view752(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).overlay((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), ignoresSafeAreaEdges: (valueArgument_Edge_Set(node.argumentValue(2), tokens) ?? .all)))
}

@MainActor @inline(never)
private func view753(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).overlay((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), in: shapeArgument(node.view(2), tokens)))
}

@MainActor @inline(never)
private func view754(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).overlay(renderView(node.view(1), tokens), alignment: (valueArgument_Alignment(node.argumentValue(2), tokens) ?? .center)))
}

@MainActor @inline(never)
private func view755(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).overlay(alignment: (valueArgument_Alignment(node.argumentValue(1), tokens) ?? .center), content: { ChildViews(nodes: node.views(2), tokens: tokens) }))
}

@available(macOS 27.1, iOS 27.1, *)
@MainActor @inline(never)
private func view756(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).overlayArrangementEdge(valueArgument_HorizontalEdge(node.argumentValue(1), tokens)))
}

@available(macOS 27.1, iOS 27.1, *)
@MainActor @inline(never)
private func view757(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).overlayArrangementEdge(valueArgument_VerticalEdge(node.argumentValue(1), tokens)))
}

@MainActor @inline(never)
private func view758(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).padding((node.cgFloat(1) ?? 0)))
}

@MainActor @inline(never)
private func view760(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).padding((valueArgument_Edge_Set(node.argumentValue(1), tokens) ?? .all), node.cgFloat(2)))
}

@MainActor @inline(never)
private func view761(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).paletteSelectionEffect((valueArgument_PaletteSelectionEffect(node.argumentValue(1), tokens) ?? value_PaletteSelectionEffect(0, tokens))))
}

@MainActor @inline(never)
private func view762(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    switch node.int(1) ?? 0 {
    case 1: return AnyView(renderView(node.view(0), tokens).pickerStyle(.inline))
    case 2: return AnyView(renderView(node.view(0), tokens).pickerStyle(.menu))
    case 3: return AnyView(renderView(node.view(0), tokens).pickerStyle(.palette))
    case 4: return AnyView(renderView(node.view(0), tokens).pickerStyle(.radioGroup))
    case 5: return AnyView(renderView(node.view(0), tokens).pickerStyle(.segmented))
    case 6: if #available(macOS 27.0, iOS 27.0, *) { return AnyView(renderView(node.view(0), tokens).pickerStyle(.tabs)) } else { return AnyView(renderView(node.view(0), tokens).pickerStyle(.automatic)) }
    default: return AnyView(renderView(node.view(0), tokens).pickerStyle(.automatic))
    }
}

@MainActor @inline(never)
private func view763(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).pointerStyle(valueArgument_PointerStyle(node.argumentValue(1), tokens)))
}

@MainActor @inline(never)
private func view765(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).position(x: (node.cgFloat(1) ?? 0), y: (node.cgFloat(2) ?? 0)))
}

@MainActor @inline(never)
private func view766(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).privacySensitive((node.bool(1) ?? true)))
}

@MainActor @inline(never)
private func view767(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    switch node.int(1) ?? 0 {
    case 1: return AnyView(renderView(node.view(0), tokens).progressViewStyle(.circular))
    case 2: return AnyView(renderView(node.view(0), tokens).progressViewStyle(.linear))
    default: return AnyView(renderView(node.view(0), tokens).progressViewStyle(.automatic))
    }
}

@MainActor @inline(never)
private func view768(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).redacted(reason: (valueArgument_RedactionReasons(node.argumentValue(1), tokens) ?? value_RedactionReasons(0, tokens))))
}

@MainActor @inline(never)
private func view769(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).replaceDisabled((node.bool(1) ?? true)))
}

@MainActor @inline(never)
private func view770(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).rotationEffect((valueArgument_Angle(node.argumentValue(1), tokens) ?? value_Angle(0, tokens)), anchor: (valueArgument_UnitPoint(node.argumentValue(2), tokens) ?? .center)))
}

@MainActor @inline(never)
private func view771(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).safeAreaInset(edge: (valueArgument_HorizontalEdge(node.argumentValue(1), tokens) ?? value_HorizontalEdge(0, tokens)), alignment: (valueArgument_VerticalAlignment(node.argumentValue(2), tokens) ?? .center), spacing: node.cgFloat(3), content: { ChildViews(nodes: node.views(4), tokens: tokens) }))
}

@MainActor @inline(never)
private func view772(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).safeAreaInset(edge: (valueArgument_VerticalEdge(node.argumentValue(1), tokens) ?? value_VerticalEdge(0, tokens)), alignment: (valueArgument_HorizontalAlignment(node.argumentValue(2), tokens) ?? .center), spacing: node.cgFloat(3), content: { ChildViews(nodes: node.views(4), tokens: tokens) }))
}

@MainActor @inline(never)
private func view773(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).safeAreaPadding((node.cgFloat(1) ?? 0)))
}

@MainActor @inline(never)
private func view775(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).safeAreaPadding((valueArgument_Edge_Set(node.argumentValue(1), tokens) ?? .all), node.cgFloat(2)))
}

@MainActor @inline(never)
private func view776(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).saturation((node.double(1) ?? 0)))
}

@MainActor @inline(never)
private func view777(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).scaleEffect((node.cgFloat(1) ?? 0), anchor: (valueArgument_UnitPoint(node.argumentValue(2), tokens) ?? .center)))
}

@MainActor @inline(never)
private func view779(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).scaleEffect(x: (node.cgFloat(1) ?? 1.0), y: (node.cgFloat(2) ?? 1.0), anchor: (valueArgument_UnitPoint(node.argumentValue(3), tokens) ?? .center)))
}

@MainActor @inline(never)
private func view780(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).scaledToFill())
}

@MainActor @inline(never)
private func view781(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).scaledToFit())
}

@MainActor @inline(never)
private func view782(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).scenePadding((valueArgument_Edge_Set(node.argumentValue(1), tokens) ?? .all)))
}

@MainActor @inline(never)
private func view783(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).scenePadding((valueArgument_ScenePadding(node.argumentValue(1), tokens) ?? value_ScenePadding(0, tokens)), edges: (valueArgument_Edge_Set(node.argumentValue(2), tokens) ?? .all)))
}

@MainActor @inline(never)
private func view784(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).scrollBounceBehavior((valueArgument_ScrollBounceBehavior(node.argumentValue(1), tokens) ?? value_ScrollBounceBehavior(0, tokens)), axes: (valueArgument_Axis_Set(node.argumentValue(2), tokens) ?? [.vertical])))
}

@MainActor @inline(never)
private func view785(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).scrollClipDisabled((node.bool(1) ?? true)))
}

@MainActor @inline(never)
private func view786(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).scrollContentBackground((valueArgument_Visibility(node.argumentValue(1), tokens) ?? value_Visibility(0, tokens))))
}

@MainActor @inline(never)
private func view787(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).scrollDisabled((node.bool(1) ?? false)))
}

@MainActor @inline(never)
private func view788(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).scrollDismissesKeyboard((valueArgument_ScrollDismissesKeyboardMode(node.argumentValue(1), tokens) ?? value_ScrollDismissesKeyboardMode(0, tokens))))
}

@MainActor @inline(never)
private func view789(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).scrollEdgeEffectHidden((node.bool(1) ?? true), for: (valueArgument_Edge_Set(node.argumentValue(2), tokens) ?? .all)))
}

@MainActor @inline(never)
private func view790(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).scrollEdgeEffectStyle(valueArgument_ScrollEdgeEffectStyle(node.argumentValue(1), tokens), for: (valueArgument_Edge_Set(node.argumentValue(2), tokens) ?? value_Edge_Set(0, tokens))))
}

@MainActor @inline(never)
private func view791(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).scrollIndicators((valueArgument_ScrollIndicatorVisibility(node.argumentValue(1), tokens) ?? value_ScrollIndicatorVisibility(0, tokens)), axes: (valueArgument_Axis_Set(node.argumentValue(2), tokens) ?? [.vertical, .horizontal])))
}

@MainActor @inline(never)
private func view792(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).scrollIndicatorsFlash(onAppear: (node.bool(1) ?? false)))
}

@MainActor @inline(never)
private func view794(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).scrollTargetLayout(isEnabled: (node.bool(1) ?? true)))
}

@MainActor @inline(never)
private func view795(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).searchCompletion((node.string(1) ?? "")))
}

@MainActor @inline(never)
private func view797(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).sectionActions(content: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view798(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).sectionIndexLabel(node.string(1)))
}

@MainActor @inline(never)
private func view800(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).selectionDisabled((node.bool(1) ?? true)))
}

@MainActor @inline(never)
private func view801(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).shadow(color: (valueArgument_Color(node.argumentValue(1), tokens) ?? Color(.sRGBLinear, white: 0, opacity: 0.33)), radius: (node.cgFloat(2) ?? 0), x: (node.cgFloat(3) ?? 0), y: (node.cgFloat(4) ?? 0)))
}

@MainActor @inline(never)
private func view802(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).sliderThumbVisibility((valueArgument_Visibility(node.argumentValue(1), tokens) ?? value_Visibility(0, tokens))))
}

@MainActor @inline(never)
private func view803(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).speechAdjustedPitch((node.double(1) ?? 0)))
}

@MainActor @inline(never)
private func view804(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).speechAlwaysIncludesPunctuation((node.bool(1) ?? true)))
}

@MainActor @inline(never)
private func view805(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).speechAnnouncementsQueued((node.bool(1) ?? true)))
}

@MainActor @inline(never)
private func view806(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).speechSpellsOutCharacters((node.bool(1) ?? true)))
}

@available(macOS 27.1, iOS 27.1, *)
@MainActor @inline(never)
private func view807(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).splitArrangementFixedLayoutSize(horizontal: (node.bool(1) ?? true), vertical: (node.bool(2) ?? true)))
}

@available(macOS 27.1, iOS 27.1, *)
@MainActor @inline(never)
private func view808(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).splitArrangementLayoutRatio(node.cgFloat(1)))
}

@available(macOS 27.1, iOS 27.1, *)
@MainActor @inline(never)
private func view809(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).splitArrangementLayoutRatio(minHorizontal: node.cgFloat(1), idealHorizontal: node.cgFloat(2), maxHorizontal: node.cgFloat(3), minVertical: node.cgFloat(4), idealVertical: node.cgFloat(5), maxVertical: node.cgFloat(6)))
}

@available(macOS 27.1, iOS 27.1, *)
@MainActor @inline(never)
private func view810(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).splitArrangementLayoutSize(minWidth: node.cgFloat(1), idealWidth: node.cgFloat(2), maxWidth: node.cgFloat(3), minHeight: node.cgFloat(4), idealHeight: node.cgFloat(5), maxHeight: node.cgFloat(6)))
}

@MainActor @inline(never)
private func view811(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).springLoadingBehavior((valueArgument_SpringLoadingBehavior(node.argumentValue(1), tokens) ?? value_SpringLoadingBehavior(0, tokens))))
}

@MainActor @inline(never)
private func view812(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).strikethrough((node.bool(1) ?? true), pattern: (valueArgument_Text_LineStyle_Pattern(node.argumentValue(2), tokens) ?? .solid), color: valueArgument_Color(node.argumentValue(3), tokens)))
}

@MainActor @inline(never)
private func view813(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).submitLabel((valueArgument_SubmitLabel(node.argumentValue(1), tokens) ?? value_SubmitLabel(0, tokens))))
}

@MainActor @inline(never)
private func view814(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).submitScope((node.bool(1) ?? true)))
}

@MainActor @inline(never)
private func view816(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).swipeActions(edge: (valueArgument_HorizontalEdge(node.argumentValue(1), tokens) ?? .trailing), allowsFullSwipe: (node.bool(2) ?? true), content: { ChildViews(nodes: node.views(3), tokens: tokens) }))
}

@available(macOS 27.0, iOS 27.0, *)
@MainActor @inline(never)
private func view817(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).swipeActionsContainer())
}

@MainActor @inline(never)
private func view818(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).symbolColorRenderingMode(valueArgument_SymbolColorRenderingMode(node.argumentValue(1), tokens)))
}

@MainActor @inline(never)
private func view819(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).symbolEffectsRemoved((node.bool(1) ?? true)))
}

@MainActor @inline(never)
private func view820(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).symbolRenderingMode(valueArgument_SymbolRenderingMode(node.argumentValue(1), tokens)))
}

@MainActor @inline(never)
private func view821(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).symbolVariableValueMode(valueArgument_SymbolVariableValueMode(node.argumentValue(1), tokens)))
}

@MainActor @inline(never)
private func view822(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).symbolVariant((valueArgument_SymbolVariants(node.argumentValue(1), tokens) ?? value_SymbolVariants(0, tokens))))
}

@MainActor @inline(never)
private func view823(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).tabItem({ ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view824(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    switch node.int(1) ?? 0 {
    case 1: return AnyView(renderView(node.view(0), tokens).tabViewStyle(.grouped))
    case 2: return AnyView(renderView(node.view(0), tokens).tabViewStyle(.sidebarAdaptable))
    case 3: return AnyView(renderView(node.view(0), tokens).tabViewStyle(.tabBarOnly))
    default: return AnyView(renderView(node.view(0), tokens).tabViewStyle(.automatic))
    }
}

@MainActor @inline(never)
private func view825(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).tableColumnHeaders((valueArgument_Visibility(node.argumentValue(1), tokens) ?? value_Visibility(0, tokens))))
}

@MainActor @inline(never)
private func view826(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    switch node.int(1) ?? 0 {
    case 1: return AnyView(renderView(node.view(0), tokens).tableStyle(.bordered))
    case 2: return AnyView(renderView(node.view(0), tokens).tableStyle(.inset))
    default: return AnyView(renderView(node.view(0), tokens).tableStyle(.automatic))
    }
}

@MainActor @inline(never)
private func view827(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).textCase(valueArgument_Text_Case(node.argumentValue(1), tokens)))
}

@MainActor @inline(never)
private func view828(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    switch node.int(1) ?? 0 {
    case 1: if #available(macOS 27.0, iOS 27.0, *) { return AnyView(renderView(node.view(0), tokens).textFieldStyle(.bordered)) } else { return AnyView(renderView(node.view(0), tokens).textFieldStyle(.automatic)) }
    case 2: return AnyView(renderView(node.view(0), tokens).textFieldStyle(.plain))
    case 3: return AnyView(renderView(node.view(0), tokens).textFieldStyle(.roundedBorder))
    case 4: return AnyView(renderView(node.view(0), tokens).textFieldStyle(.squareBorder))
    default: return AnyView(renderView(node.view(0), tokens).textFieldStyle(.automatic))
    }
}

@available(macOS 27.0, iOS 27.0, *)
@MainActor @inline(never)
private func view829(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).textInputBorderShape((valueArgument_TextInputBorderShape(node.argumentValue(1), tokens) ?? value_TextInputBorderShape(0, tokens))))
}

@MainActor @inline(never)
private func view830(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).textInputCompletion((node.string(1) ?? "")))
}

@MainActor @inline(never)
private func view831(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).textInputFormattingControlVisibility((valueArgument_Visibility(node.argumentValue(1), tokens) ?? value_Visibility(0, tokens)), for: (valueArgument_TextInputFormattingControlPlacement_Set(node.argumentValue(2), tokens) ?? value_TextInputFormattingControlPlacement_Set(0, tokens))))
}

@MainActor @inline(never)
private func view834(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).textInputSuggestions({ ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view835(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).textScale((valueArgument_Text_Scale(node.argumentValue(1), tokens) ?? value_Text_Scale(0, tokens)), isEnabled: (node.bool(2) ?? true)))
}

@MainActor @inline(never)
private func view836(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).textSelectionAffinity((valueArgument_TextSelectionAffinity(node.argumentValue(1), tokens) ?? value_TextSelectionAffinity(0, tokens))))
}

@MainActor @inline(never)
private func view837(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).tint(valueArgument_Color(node.argumentValue(1), tokens)))
}

@MainActor @inline(never)
private func view838(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).tint(valueArgument_ColorStyleValue(node.argumentValue(1), tokens)))
}

@MainActor @inline(never)
private func view839(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    switch node.int(1) ?? 0 {
    case 1: return AnyView(renderView(node.view(0), tokens).toggleStyle(.button))
    case 2: return AnyView(renderView(node.view(0), tokens).toggleStyle(.checkbox))
    case 3: return AnyView(renderView(node.view(0), tokens).toggleStyle(.`switch`))
    default: return AnyView(renderView(node.view(0), tokens).toggleStyle(.automatic))
    }
}

@MainActor @inline(never)
private func view840(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).tracking((node.cgFloat(1) ?? 0)))
}

@MainActor @inline(never)
private func view842(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).transition((valueArgument_AnyTransition(node.argumentValue(1), tokens) ?? value_AnyTransition(0, tokens))))
}

@MainActor @inline(never)
private func view843(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).truncationMode((valueArgument_Text_TruncationMode(node.argumentValue(1), tokens) ?? value_Text_TruncationMode(0, tokens))))
}

@MainActor @inline(never)
private func view844(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).typeSelectEquivalent((node.key(1, tokens) ?? LocalizedStringKey(""))))
}

@MainActor @inline(never)
private func view845(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).typeSelectEquivalent((node.resource(1) ?? LocalizedStringResource(stringLiteral: ""))))
}

@MainActor @inline(never)
private func view846(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).typeSelectEquivalent((node.string(1) ?? "")))
}

@MainActor @inline(never)
private func view849(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).typesettingLanguage((valueArgument_TypesettingLanguage(node.argumentValue(1), tokens) ?? value_TypesettingLanguage(0, tokens)), isEnabled: (node.bool(2) ?? true)))
}

@MainActor @inline(never)
private func view850(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).underline((node.bool(1) ?? true), pattern: (valueArgument_Text_LineStyle_Pattern(node.argumentValue(2), tokens) ?? .solid), color: valueArgument_Color(node.argumentValue(3), tokens)))
}

@MainActor @inline(never)
private func view851(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).unredacted())
}

@MainActor @inline(never)
private func view852(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).writingDirection(strategy: (valueArgument_Text_WritingDirectionStrategy(node.argumentValue(1), tokens) ?? value_Text_WritingDirectionStrategy(0, tokens))))
}

@MainActor @inline(never)
private func view853(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).writingToolsAffordanceVisibility((valueArgument_Visibility(node.argumentValue(1), tokens) ?? value_Visibility(0, tokens))))
}

@MainActor @inline(never)
private func view854(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).writingToolsBehavior((valueArgument_WritingToolsBehavior(node.argumentValue(1), tokens) ?? value_WritingToolsBehavior(0, tokens))))
}

@MainActor @inline(never)
private func view855(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).zIndex((node.double(1) ?? 0)))
}

@MainActor @inline(never)
private func view856(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(ViewThatFits(in: (valueArgument_Axis_Set(node.argumentValue(0), tokens) ?? [.horizontal, .vertical]), content: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view857(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(ZStack(alignment: (valueArgument_Alignment(node.argumentValue(0), tokens) ?? .center), content: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

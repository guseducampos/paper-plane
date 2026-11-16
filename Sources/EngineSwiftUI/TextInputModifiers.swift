import EngineVM
import SwiftUI

let keyboardTypeAPI = -45
let textContentTypeAPI = -46

struct TextInputModifier: View {
    let node: ViewNode
    let tokens: RenderContext

    var body: some View {
        let receiver = renderView(node.view(0), tokens)
        #if os(iOS)
        let index = node.int(1) ?? 0
        if node.api == keyboardTypeAPI {
            receiver.keyboardType(keyboardTypes.indices.contains(index) ? keyboardTypes[index] : .default)
        } else {
            receiver.textContentType(contentTypes.indices.contains(index) ? contentTypes[index] : nil)
        }
        #else
        receiver
        #endif
    }
}

#if os(iOS)
import UIKit

private let keyboardTypes: [UIKeyboardType] = [
    .default, .asciiCapable, .numbersAndPunctuation, .URL, .numberPad, .phonePad, .namePhonePad,
    .emailAddress, .decimalPad, .twitter, .webSearch, .asciiCapableNumberPad,
]

private let contentTypes: [UITextContentType] = [
    .name, .namePrefix, .givenName, .middleName, .familyName, .nameSuffix, .nickname, .jobTitle,
    .organizationName, .location, .fullStreetAddress, .streetAddressLine1, .streetAddressLine2,
    .addressCity, .addressState, .addressCityAndState, .sublocality, .countryName, .postalCode,
    .telephoneNumber, .emailAddress, .URL, .username,
]
#endif

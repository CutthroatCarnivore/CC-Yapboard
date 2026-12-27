import SwiftUI

/// Cutthroat Carnivore colors: black, blood red, bone.
enum Brand {
    static let black = UIColor(red: 0x10/255, green: 0x10/255, blue: 0x15/255, alpha: 1)
    static let coal = UIColor(red: 0x1E/255, green: 0x1C/255, blue: 0x25/255, alpha: 1)
    static let ash = UIColor(red: 0x35/255, green: 0x32/255, blue: 0x3E/255, alpha: 1)
    static let red = UIColor(red: 1, green: 0x29/255, blue: 0x4D/255, alpha: 1)
    static let bone = UIColor(red: 1, green: 0xF5/255, blue: 0xEC/255, alpha: 1)
    static let smoke = UIColor(red: 0xBC/255, green: 0xB9/255, blue: 0xC6/255, alpha: 1)

    static func display(_ size: CGFloat, _ weight: UIFont.Weight = .black) -> UIFont {
        .systemFont(ofSize: size, weight: weight, width: .condensed)
    }
}

extension Color {
    static let ccBlack = Color(uiColor: Brand.black)
    static let ccCoal = Color(uiColor: Brand.coal)
    static let ccAsh = Color(uiColor: Brand.ash)
    static let ccRed = Color(uiColor: Brand.red)
    static let ccBone = Color(uiColor: Brand.bone)
    static let ccSmoke = Color(uiColor: Brand.smoke)
}

extension Font {
    static func cc(_ size: CGFloat, _ weight: Font.Weight = .black) -> Font {
        .system(size: size, weight: weight).width(.condensed)
    }
}

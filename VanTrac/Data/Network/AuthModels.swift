import Foundation

struct MobileLoginRequestDTO: Encodable {
    let username: String
    let password: String
}

struct MobileRefreshRequestDTO: Encodable {
    let refreshToken: String
}

struct MobileLogoutRequestDTO: Encodable {
    let refreshToken: String
}

struct MobileLogoutResponseDTO: Decodable {
    let success: Bool?
}

struct MobileAuthResponseDTO: Decodable {
    let success: Bool?
    let accessToken: String
    let exp: Int?
    let refreshToken: String
    let refreshExp: Int?
    let user: String?
    let role: String?

    private enum CodingKeys: String, CodingKey {
        case success
        case accessToken
        case token
        case exp
        case refreshToken
        case refreshExp
        case user
        case role
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        success = try container.decodeIfPresent(Bool.self, forKey: .success)
        accessToken = try container.decodeIfPresent(String.self, forKey: .accessToken)
            ?? container.decode(String.self, forKey: .token)
        exp = try container.decodeIfPresent(Int.self, forKey: .exp)
        refreshToken = try container.decode(String.self, forKey: .refreshToken)
        refreshExp = try container.decodeIfPresent(Int.self, forKey: .refreshExp)
        user = try container.decodeIfPresent(String.self, forKey: .user)
        role = try container.decodeIfPresent(String.self, forKey: .role)
    }
}

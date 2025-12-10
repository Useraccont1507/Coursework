import Fluent
import Vapor

struct UserDTO: Content, Validatable {
    var email: String
    var password: String
    var nickname: String
    var avatarImageUrl: String?
    var role: String
    
    static func validations(_ v: inout Validations) {
        v.add("email", as: String.self, is: .email)
        v.add("password", as: String.self, is: .count(8...))
        v.add("nickname", as: String.self, is: .count(4...))
        v.add("avatarImageUrl", as: String.self, is: .url)
        v.add("role", as: String.self, is: .in(["regular", "admin"]))
    }
}

extension UserDTO {
    func toModel() throws -> User {
        User (
            email: self.email,
            passwordHash: try Bcrypt.hash(self.password),
            nickname: self.nickname,
            avatarImageUrl: self.avatarImageUrl,
            role: UserRole(rawValue: self.role) ?? UserRole.regular
        )
    }
}

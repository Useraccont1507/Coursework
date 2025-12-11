import Fluent
import Vapor

struct UserInputDTO: Content, Validatable {
    let email: String
    let password: String
    let nickname: String
    let avatarImageUrl: String?
    let role: String
    
    static func validations(_ v: inout Validations) {
        v.add("email", as: String.self, is: .email)
        v.add("password", as: String.self, is: .count(8...))
        v.add("nickname", as: String.self, is: .nicknameValidator)
        v.add("avatarImageUrl", as: String.self, is: .url)
        v.add("role", as: String.self, is: .in(["regular", "admin"]))
    }
}

extension UserInputDTO {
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

struct UserOutputDTO: Content {
    let id: UUID
    let email: String
    let nickname: String
    let avatarImageUrl: String?
    let role: String
}

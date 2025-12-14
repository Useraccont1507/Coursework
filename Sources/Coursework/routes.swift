import Fluent
import Vapor

func routes(_ app: Application) throws {
    //MARK: - Auth
    let authController = AuthController()
    let accountController = AccountController()
    app.group("api", "auth") { auth in
        auth.post("register", use: authController.register)
        auth.post("authorize", use: authController.authorize)
    }
    app.group("api", "account") { auth in
        auth.put("resetPassword", use: accountController.resetPassword)
        auth.put("resetNickname", use: accountController.resetNickname)
    }
}

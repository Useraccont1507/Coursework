import Fluent
import Vapor

func routes(_ app: Application) throws {
    //MARK: - Auth
    let controller = AuthController()
    app.group("api", "auth") { auth in
        auth.post("register", use: controller.register)
        auth.post("authorize", use: controller.authorize)
    }
}

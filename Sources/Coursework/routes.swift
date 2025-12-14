import Fluent
import Vapor

func routes(_ app: Application) throws {
    //MARK: - Auth
    let authController = AuthController()
    let accountController = AccountController()
    let blocksController = BlocksController()
    app.group("api", "auth") { auth in
        auth.post("register", use: authController.register)
        auth.post("authorize", use: authController.authorize)
        auth.post("authorizeWithToken", use: authController.authorizeWithToken)
    }
    app.group("api", "account") { account in
        account.get(use: accountController.getAccount)
        account.put("resetPassword", use: accountController.resetPassword)
        account.put("resetNickname", use: accountController.resetNickname)
        account.delete(use: accountController.deleteAccount)
    }
    app.group("api", "blocks") { account in
        account.get(use: blocksController.getBlock)
        account.post(use: blocksController.addBlock)
        account.put(use: blocksController.editBlock)
        account.delete(use: blocksController.deleteBlock)
    }
}

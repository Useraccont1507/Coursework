import Fluent
import Vapor

func routes(_ app: Application) throws {
    //MARK: - Auth
    let authController = AuthController()
    let accountController = AccountController()
    let blocksController = BlocksController()
    let postController = PostController()
    let commentController = CommentController()
    let likeController = LikeController()
    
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
    app.group("api", "post") { post in
        post.post(use: postController.createPost)
        post.get(":postID", use: postController.getPost)
        post.put(":postID", use: postController.editPost)
        post.delete(":postID", use: postController.deletePost)
    }
    app.group("api", "comment") { comment in
        comment.post(use: commentController.createComment)
        comment.get(":postId", "count", use: commentController.getCommentsCount)
        comment.get(":postId", use: commentController.getComments)
        comment.put(":commentId", use: commentController.editComment)
        comment.delete(":commentId", use: commentController.deleteComment)
    }
    app.group("api", "like") { like in
        like.post("likes", use: likeController.likePost)
        like.delete("post", ":postID", use: likeController.unlikePost)
        like.post("comment", use: likeController.likeComment)
        like.delete("comment", ":commentID", use: likeController.unlikeComment)
    }
}

import Fluent
import Vapor

func routes(_ app: Application) throws {
    let authController = AuthController()
    let accountController = AccountController()
    let blocksController = BlocksController()
    let postController = PostController()
    let commentController = CommentController()
    let likeController = LikeController()
    let profileController = ProfileController()
    let feedController = FeedController()
    let reportController = ReportController()
    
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
    
    app.group("api", "blocks") { blocks in
        blocks.get(use: blocksController.getBlock)
        blocks.post(use: blocksController.addBlock)
        blocks.put(use: blocksController.editBlock)
        blocks.delete(use: blocksController.deleteBlock)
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
    
    app.group("api", "likes") { likes in
        likes.post("post", ":postID", use: likeController.likePost)
        likes.delete("post", ":postID", use: likeController.unlikePost)
        
        likes.post("comment", ":commentID", use: likeController.likeComment)
        likes.delete("comment", ":commentID", use: likeController.unlikeComment)
    }
    
    app.group("api", "users") { users in
        users.get(":userId", "posts", use: profileController.getUserPosts)
        users.get(":userId", "followers", use: profileController.getFollowers)
        users.get(":userId", "following", use: profileController.getFollowing)
        users.post(":userId", "subscribe", use: profileController.subscribe)
        users.post(":userId", "cancelSubscribtion", use: profileController.cancelSubscribtion)
    }
    
    app.get("api", "feed", use: feedController.getFeed)
 
    app.group("api", "report") { report in
        report.get(use: reportController.getReports)
        report.post("post", ":postId", use: reportController.reportPost)
        report.post("comment", ":commentId", use: reportController.reportComment)
    }
}

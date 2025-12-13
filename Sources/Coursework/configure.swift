import NIOSSL
import Fluent
import FluentPostgresDriver
import Leaf
import Vapor

// configures your application
public func configure(_ app: Application) async throws {
    let host = Environment.get("DATABASE_HOST") ?? "db"
    let port = Environment.get("DATABASE_PORT").flatMap(Int.init) ?? 5432
    let username = Environment.get("DATABASE_USERNAME") ?? "vapor_username"
    let password = Environment.get("DATABASE_PASSWORD") ?? "vapor_password"
    let database = Environment.get("DATABASE_NAME") ?? "vapor_database"
    
    app.databases.use(
            .postgres(
                hostname: host,
                port: port,
                username: username,
                password: password,
                database: database
            ),
            as: .psql
        )
    
    let config = SQLPostgresConfiguration(
            hostname: host,
            port: port,
            username: username,
            password: password,
            database: database,
            tls: .disable,
            )
    app.databases.use(.postgres(configuration: config), as: .psql)
    app.migrations.add(CreateUser())
    app.migrations.add(CreateBlock())
    app.migrations.add(CreateUserFollowers())
    app.migrations.add(CreatePost())
    app.migrations.add(CreateTag())
    app.migrations.add(CreatePostTag())
    app.migrations.add(CreatePostLike())
    app.migrations.add(CreateComment())
    app.migrations.add(CreateCommentLike())
    app.migrations.add(CreateUserTokens())
    app.migrations.add(AddExpirataionUserToken())
    try await app.autoMigrate()
    
    app.views.use(.leaf)
    
    // Маршрути
    try routes(app)
}


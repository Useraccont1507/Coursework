# Coursework

## Опис проєкту
Back-end додаток соціальної мережі з підтримкою постів, коментарів, лайків, підписок та системи скарг (аналог Instagram).

## Члени команди
Верезей Ілля Олексійович ІМ-42

---

## Технологічний стек

- **Мова програмування:** Swift 6.x
- **Backend-фреймворк:** Vapor 4
- **ORM / SQL Builder:** Fluent
- **База даних:** PostgreSQL
- **Тестування:** XCTest / VaporTesting
- **Контейнеризація:** Docker, Docker Compose

---

## Інструкції з налаштування

### 1. Клонування репозиторію
```bash
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"

brew install vapor/tap/vapor

git clone https://github.com/Useraccont1507/Coursework
```
### 2. Запуск
```bash
cd Coursework

Запуск додатку:

open Package.swift
swift build
swift run

docker compose build
docker compose up -d db
docker compose run --rm migrate
docker compose up app
```
### 3. Запуск тестів
```bash
swift test
```
### 4. Запуск конкретного файлу з тестами
```bash
swift test --filter AuthControllerTests
```

## Огляд структури проєкту

Проєкт написаний відповідно до документації фреймворку **Vapor** з розділенням відповідальностей між контроллерами.
Sources/
├── App/
│ ├── Controllers/
│ ├── Models/
│ ├── DTO/
│ ├── Migrations/
│ ├── Routes/
│ └── configure.swift
│
Tests/
├── CourseworkTests/


### Пояснення структури

- **Controllers/**  
  Містить контролери, які відповідають за обробку запитів, валідацію вхідних даних та формування відповідей API.

- **Models/**  
  Моделі бази даних, реалізовані за допомогою Fluent. Описують таблиці, зв’язки між ними та бізнес-сутності.

- **DTO/**  
  Data Transfer Objects — структури, що використовуються для передачі даних між сервером і клієнтом.

- **Migrations/**  
  Міграції бази даних, які відповідають за створення, зміну та видалення таблиць і індексів.

- **Routes/**  
  Реєстрація маршрутів API та прив’язка їх до відповідних контролерів.

- **configure.swift**  
  Основний файл конфігурації застосунку. Містить налаштування бази даних, міграцій та роутів.

## Основні запити

### Автентифікація
Plain textANTLR4BashCC#CSSCoffeeScriptCMakeDartDjangoDockerEJSErlangGitGoGraphQLGroovyHTMLJavaJavaScriptJSONJSXKotlinLaTeXLessLuaMakefileMarkdownMATLABMarkupObjective-CPerlPHPPowerShell.propertiesProtocol BuffersPythonRRubySass (Sass)Sass (Scss)SchemeSQLShellSwiftSVGTSXTypeScriptWebAssemblyYAMLXML``   ## Основні запити  ### 1. Аутентифікація  **POST** `/auth/register`  Реєстрація нового користувача.  **Headers:**  ```text  Content-Type: application/json   ``

### 1\. Реєстрація нового користувача.

**POST** /auth/register

**Input (JSON Body):** На основі UserRegisterDTO:

JSON

Plain textANTLR4BashCC#CSSCoffeeScriptCMakeDartDjangoDockerEJSErlangGitGoGraphQLGroovyHTMLJavaJavaScriptJSONJSXKotlinLaTeXLessLuaMakefileMarkdownMATLABMarkupObjective-CPerlPHPPowerShell.propertiesProtocol BuffersPythonRRubySass (Sass)Sass (Scss)SchemeSQLShellSwiftSVGTSXTypeScriptWebAssemblyYAMLXML`   {    "email": "user@example.com",    "password": "password123",    "nickname": "cool_user",    "role": "regular",     "avatarImageUrl": "[https://example.com/avatar.jpg](https://example.com/avatar.jpg)"  }   `

_(Поле avatarImageUrl та role є опціональними)_

**Output (JSON Body):** На основі TokenDTO:

JSON

Plain textANTLR4BashCC#CSSCoffeeScriptCMakeDartDjangoDockerEJSErlangGitGoGraphQLGroovyHTMLJavaJavaScriptJSONJSXKotlinLaTeXLessLuaMakefileMarkdownMATLABMarkupObjective-CPerlPHPPowerShell.propertiesProtocol BuffersPythonRRubySass (Sass)Sass (Scss)SchemeSQLShellSwiftSVGTSXTypeScriptWebAssemblyYAMLXML`   {    "token": "QWERTY12345ASDFG..."  }   `

**POST** /auth/authorize

Вхід у систему.

**Headers:**

Plaintext

Plain textANTLR4BashCC#CSSCoffeeScriptCMakeDartDjangoDockerEJSErlangGitGoGraphQLGroovyHTMLJavaJavaScriptJSONJSXKotlinLaTeXLessLuaMakefileMarkdownMATLABMarkupObjective-CPerlPHPPowerShell.propertiesProtocol BuffersPythonRRubySass (Sass)Sass (Scss)SchemeSQLShellSwiftSVGTSXTypeScriptWebAssemblyYAMLXML`   Content-Type: application/json   `

**Input (JSON Body):** На основі UserAuthDTO:

JSON

Plain textANTLR4BashCC#CSSCoffeeScriptCMakeDartDjangoDockerEJSErlangGitGoGraphQLGroovyHTMLJavaJavaScriptJSONJSXKotlinLaTeXLessLuaMakefileMarkdownMATLABMarkupObjective-CPerlPHPPowerShell.propertiesProtocol BuffersPythonRRubySass (Sass)Sass (Scss)SchemeSQLShellSwiftSVGTSXTypeScriptWebAssemblyYAMLXML`   {    "email": "user@example.com",    "password": "password123"  }   `

**Output (JSON Body):** На основі TokenDTO:

JSON

Plain textANTLR4BashCC#CSSCoffeeScriptCMakeDartDjangoDockerEJSErlangGitGoGraphQLGroovyHTMLJavaJavaScriptJSONJSXKotlinLaTeXLessLuaMakefileMarkdownMATLABMarkupObjective-CPerlPHPPowerShell.propertiesProtocol BuffersPythonRRubySass (Sass)Sass (Scss)SchemeSQLShellSwiftSVGTSXTypeScriptWebAssemblyYAMLXML`   {    "token": "QWERTY12345ASDFG..."  }   `

### 2\. Стрічка (Feed)

**GET** /api/feed

Отримання стрічки постів.

**Headers:**

Plaintext

Plain textANTLR4BashCC#CSSCoffeeScriptCMakeDartDjangoDockerEJSErlangGitGoGraphQLGroovyHTMLJavaJavaScriptJSONJSXKotlinLaTeXLessLuaMakefileMarkdownMATLABMarkupObjective-CPerlPHPPowerShell.propertiesProtocol BuffersPythonRRubySass (Sass)Sass (Scss)SchemeSQLShellSwiftSVGTSXTypeScriptWebAssemblyYAMLXML`   Content-Type: application/json  token: QWERTY12345ASDFG-TOKEN-VALUE...   `

**Input (Query Params):** Параметри в URL: ?page=1&per=10

**Output (JSON Body):** Vapor повертає об'єкт Page, який містить масив items (це PostOutputDTO) та metadata:

JSON

Plain textANTLR4BashCC#CSSCoffeeScriptCMakeDartDjangoDockerEJSErlangGitGoGraphQLGroovyHTMLJavaJavaScriptJSONJSXKotlinLaTeXLessLuaMakefileMarkdownMATLABMarkupObjective-CPerlPHPPowerShell.propertiesProtocol BuffersPythonRRubySass (Sass)Sass (Scss)SchemeSQLShellSwiftSVGTSXTypeScriptWebAssemblyYAMLXML`   {    "items": [      {        "id": "123e4567-e89b-12d3-a456-426614174000",        "title": "Мій відпочинок",        "text": "Дуже класний опис посту...",        "imageUrl": "[https://example.com/photo.jpg](https://example.com/photo.jpg)",        "createdAt": 1734258000,        "totalLikes": 42,        "totalComments": 5      },      {        "id": "987fcdeb-51a2-43c1-z987-123456789012",        "title": "Новина дня",        "text": null,        "imageUrl": "[https://news.com/img.png](https://news.com/img.png)",        "createdAt": 1734257000,        "totalLikes": 0,        "totalComments": 0      }    ],    "metadata": {      "page": 1,      "per": 10,      "total": 50    }  }   `

### 3\. Контент

**POST** /api/post

Створення посту.

**Headers:**

Plaintext

Plain textANTLR4BashCC#CSSCoffeeScriptCMakeDartDjangoDockerEJSErlangGitGoGraphQLGroovyHTMLJavaJavaScriptJSONJSXKotlinLaTeXLessLuaMakefileMarkdownMATLABMarkupObjective-CPerlPHPPowerShell.propertiesProtocol BuffersPythonRRubySass (Sass)Sass (Scss)SchemeSQLShellSwiftSVGTSXTypeScriptWebAssemblyYAMLXML`   Content-Type: application/json  token: QWERTY12345ASDFG-TOKEN-VALUE...   `

**Input (JSON Body):** На основі PostInputDTO:

JSON

Plain textANTLR4BashCC#CSSCoffeeScriptCMakeDartDjangoDockerEJSErlangGitGoGraphQLGroovyHTMLJavaJavaScriptJSONJSXKotlinLaTeXLessLuaMakefileMarkdownMATLABMarkupObjective-CPerlPHPPowerShell.propertiesProtocol BuffersPythonRRubySass (Sass)Sass (Scss)SchemeSQLShellSwiftSVGTSXTypeScriptWebAssemblyYAMLXML`   {    "title": "Заголовок посту",    "text": "Текст посту (необов'язково)",    "imageUrl": "[https://example.com/image.png](https://example.com/image.png)"  }   `

**Output:** Тіло відповіді порожнє. Статус код 200 OK.

**POST** /api/comment

Створення коментаря.

**Headers:**

Plaintext

Plain textANTLR4BashCC#CSSCoffeeScriptCMakeDartDjangoDockerEJSErlangGitGoGraphQLGroovyHTMLJavaJavaScriptJSONJSXKotlinLaTeXLessLuaMakefileMarkdownMATLABMarkupObjective-CPerlPHPPowerShell.propertiesProtocol BuffersPythonRRubySass (Sass)Sass (Scss)SchemeSQLShellSwiftSVGTSXTypeScriptWebAssemblyYAMLXML`   Content-Type: application/json  token: QWERTY12345ASDFG-TOKEN-VALUE...   `

**Input (JSON Body):** На основі CommentInputDTO:

JSON

Plain textANTLR4BashCC#CSSCoffeeScriptCMakeDartDjangoDockerEJSErlangGitGoGraphQLGroovyHTMLJavaJavaScriptJSONJSXKotlinLaTeXLessLuaMakefileMarkdownMATLABMarkupObjective-CPerlPHPPowerShell.propertiesProtocol BuffersPythonRRubySass (Sass)Sass (Scss)SchemeSQLShellSwiftSVGTSXTypeScriptWebAssemblyYAMLXML`   {    "text": "Це мій коментар!",    "postId": "123e4567-e89b-12d3-a456-426614174000",    "parentCommentId": null  }   `

_(Якщо це відповідь на інший коментар, замість null треба вказати UUID батьківського коментаря)_

**Output:** Тіло відповіді порожнє. Статус код 200 OK.

### 4\. Лайки

**POST** /api/likes/post/:postID

Лайк посту.

**Headers:**

Plaintext

Plain textANTLR4BashCC#CSSCoffeeScriptCMakeDartDjangoDockerEJSErlangGitGoGraphQLGroovyHTMLJavaJavaScriptJSONJSXKotlinLaTeXLessLuaMakefileMarkdownMATLABMarkupObjective-CPerlPHPPowerShell.propertiesProtocol BuffersPythonRRubySass (Sass)Sass (Scss)SchemeSQLShellSwiftSVGTSXTypeScriptWebAssemblyYAMLXML`   Content-Type: application/json  token: QWERTY12345ASDFG-TOKEN-VALUE...   `

**URL Example:** /api/likes/post/123e4567-e89b-12d3-a456-426614174000

**Input:** Тіло запиту порожнє.

**Output:** Тіло відповіді порожнє.

*   Статус код 201 Created (якщо лайк поставлено вперше).
    
*   Статус код 200 OK (якщо лайк вже стояв).

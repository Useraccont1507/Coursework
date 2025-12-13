
#Схема бд

База даних спроектована на основі реляційної моделі (PostgreSQL) для забезпечення роботи соціальної мережі. Для ідентифікації записів у всіх сутностях використовується тип UUID, що забезпечує унікальність і безпеку посилань. Стратегія цілісності даних (Referential Integrity) здебільшого налаштована на ON DELETE CASCADE, щоб уникнути накопичення сирітських записів при видаленні користувачів або контенту.

**Детальний опис сутностей**

1\. users (Користувачі)

Центральна сутність системи.

Primary Key: id (UUID)

Атрибути:

email: Text, Unique, Required — унікальна пошта для входу.

password\_hash: Text, Required — хеш пароля.

nickname: Text, Unique, Required — унікальне ім'я користувача.

avatar\_image\_url: Text, Required — посилання на зображення профілю.

created\_at: Date — дата реєстрації (за замовчуванням now()).

role: Text — роль у системі (за замовчуванням 'regular').

2\. blocks (Блокування)

Сутність для обмеження доступу користувачів (бан-лист). Реалізовано зв'язок One-to-One з користувачем.

Primary Key: id (UUID)

Foreign Keys:

user\_id → users(id) (Unique).

Атрибути:

type, reason, initiator: текстові поля для опису блокування.

due\_to: час закінчення блокування.

createdAd: час створення запису.

3\. userFollowers (Підписки)

Проміжна таблиця для реалізації зв'язку Many-to-Many між користувачами (підписник — той, на кого підписались).

Primary Key: id (UUID)

Foreign Keys:

follower\_id → users(id).

followed\_id → users(id).

Обмеження (Constraints):

UNIQUE(follower\_id, followed\_id) — запобігає дублюванню підписок.

CHECK (follower\_id <> followed\_id) — забороняє підписку на самого себе.

4\. posts (Публікації)

Таблиця для зберігання основного контенту.

Primary Key: id (UUID)

Foreign Keys:

user\_id → users(id).

Атрибути:

title, text, imageUrl.

createdAt: дата створення публікації.

5\. Tag (Теги)

Словник тегів для категоризації контенту.

Primary Key: id (UUID)

Атрибути:

text: Text, Required — текст тегу.

6\. PostTag (Зв'язок постів і тегів)

Проміжна таблиця для зв'язку Many-to-Many.

Primary Key: id (UUID)

Foreign Keys:

post\_id → posts(id).

tag\_id → Tag(id).

Обмеження (Constraints):

CHECK (post\_id <> tag\_id) — технічна перевірка на розбіжність ID.

7\. postLikes (Лайки постів)

Фіксує факт вподобання посту користувачем.

Primary Key: id (UUID)

Foreign Keys:

post\_id → posts(id).

user\_id → users(id).

Обмеження (Constraints):

CHECK (post\_id <> user\_id) — перевірка на нерівність ідентифікаторів сутності та користувача.

8\. comments (Коментарі)

Зберігає обговорення під постами. Підтримує ієрархічну (деревоподібну) структуру через посилання на батьківський коментар.

Primary Key: id (UUID)

Foreign Keys:

user\_id → users(id) — автор.

post\_id → posts(id) — до якого посту належить.

parrentComment\_id → comments(id) — для відповідей на коментарі (може бути NULL).

Атрибути:

text: зміст коментаря.

createdAt: часова мітка.

9\. commentLikes (Лайки коментарів)

Фіксує вподобання коментарів.

Primary Key: id (UUID)

Foreign Keys:

comment\_id → comments(id).

user\_id → users(id).

Обмеження (Constraints):

CHECK (comment\_id <> user\_id) — перевірка на нерівність ідентифікаторів коментаря та користувача.

9\. user_token (токени для автентифікацї)

Primary Key: id (UUID)

Foreign Keys:

user\_id → users(id).

expired_at: дата закінчення сроку.

Обмеження (Constraints):

UNIQUE (кожен токен - унікальний)

CHECK (comment\_id <> user\_id) — перевірка на нерівність ідентифікаторів коментаря та користувача.

**Типи зв'язків (ER-аналіз)**

One-to-One (1:1):

Users ↔ Blocks: Кожен користувач може мати лише один активний запис про блокування (забезпечується UNIQUE constraint на user\_id в таблиці blocks).

One-to-Many (1:N):

Users → Posts: Один користувач може створити багато постів.

Users → Comments: Один користувач може написати багато коментарів.

Posts → Comments: Один пост може мати багато коментарів.

Comments → Comments: Один коментар може мати багато відповідей (дочірніх коментарів).

Many-to-Many (N:M):

Users ↔ Users (через userFollowers): Реалізація соціального графа підписок.

Posts ↔ Tags (через PostTag): Пост може мати багато тегів, тег може бути на багатьох постах.

Users ↔ Posts (через postLikes): Лайки до публікацій.

Users ↔ Comments (через commentLikes): Лайки до коментарів

![diagram](BDScheme.drawio.svg)

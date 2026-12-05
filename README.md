# BookClub 💜
### Every book has its own stories to tell.

BookClub is a community-based mobile application designed to connect readers and book owners through **book sharing, borrowing, and exchanging**. It encourages reading, promotes resource sharing, and helps make books more accessible within local communities.

---

## 📖 About the Project

BookClub provides a platform where community members can share books, discover available titles, request to borrow books, and exchange books with other members.

Users can participate as Readers, Book Owners, or both, making it easier to build a collaborative book-sharing community.

## ✨ Features

### 1. User Authentication
- User registration and login
- Secure session management
- User profile management

### 2. Book Discovery
- Browse recently shared books
- Explore the community book catalog
- Search books by title or author
- Filter books by genre
- View book details and cover images

### 3. Book Management
- Share books with the community
- Upload book cover images
- Edit book information
- Replace existing book covers
- Remove shared books

### 4. Borrowing System
- Submit borrowing requests
- Receive borrowing notifications
- Approve or reject requests as a Book Owner
- Track borrowing activities
- Manage book returns
- Automatically update book availability

### 5. Book Exchange
- Send book exchange requests
- Accept or reject exchange requests
- Confirm exchanges between members
- Transfer book ownership after successful confirmation
- Prevent exchanges when books have active borrowing transactions

### 6. Notifications
- Receive borrowing request updates
- Get approval and rejection notifications
- Receive exchange request notifications
- Track exchange status updates

### 7. User Profiles
- View account information
- Manage Reader and Book Owner roles
- Access profile information and account options

---

## 🛠️ Technologies Used

| Technology | Purpose |
|---|---|
| Flutter | Mobile application development |
| Dart | Programming language |
| Supabase | Backend services |
| PostgreSQL | Database management |
| Supabase Authentication | User authentication |
| Supabase Storage | Book cover image storage |

## 🎨 Design

BookClub uses a soft purple visual theme to create a welcoming and comfortable reading-community experience.

**Color palette:**
- Deep Plum — `#49345F`
- Muted Purple — `#8064A2`
- Lavender — `#B9A2D1`
- Soft Lavender — `#F2ECF7`
- Warm White — `#FAF8FC`

## 📱 Platform

- Android

## 🚀 Getting Started

### Prerequisites

Before running the project, install:

- Flutter SDK
- Dart SDK
- Android Studio or Visual Studio Code
- Android emulator or Android device
- A Supabase project

### Installation

1. Clone the repository:

   ```bash
   git clone https://github.com/vixea118/BookClub.git
   ```

2. Navigate to the project directory:

   ```bash
   cd BookClub
   ```

3. Install dependencies:

   ```bash
   flutter pub get
   ```

4. Configure your Supabase project credentials using the project's Supabase configuration.

5. Run the application:

   ```bash
   flutter run
   ```

### Build APK

To generate a release APK, run:

```bash
flutter build apk --release
```

The generated APK will be located at:

```text
build/app/outputs/flutter-apk/app-release.apk
```

## 📂 Project Structure

```text
BookClub/
├── android/
├── assets/
├── lib/
│   ├── core/
│   ├── screens/
│   ├── widgets/
│   └── main.dart
├── test/
├── pubspec.yaml
└── README.md
```

## 🎯 Project Objective

The main objective of BookClub is to encourage a culture of reading and community participation by providing a convenient digital platform for sharing, borrowing, and exchanging books.

Through this application, community members can connect with fellow readers, discover new books, and give previously read books another opportunity to be enjoyed.

---

## 👩‍💻 Project Information

**Project Name:** BookClub  
**Project Type:** Mobile Application  
**Platform:** Android  
**Development Framework:** Flutter  
**Backend:** Supabase  

**GitHub Repository:**  
https://github.com/vixea118/BookClub

---

*BookClub — Share a book. Discover a story. Build a community.* 💜

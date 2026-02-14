# Library Management System

A comprehensive Library Management System built with Node.js, Express, and SQL Server. This project allows for managing books, members, and borrowing transactions through a modern web interface.

## 🚀 Features

- **Book Management**: Full CRUD operations for books.
- **User/Member Management**: track library members and their membership status.
- **Borrowing System**: Automated borrowing and returning system using SQL Server Stored Procedures.
- **Analytics & Reports**:
  - Active Borrowings View
  - Overdue Items Tracker
  - User Statistics and Fine Management
- **Database Logic**: Triggers for inventory updates and automatic fine calculations.

## 🛠️ Tech Stack

- **Frontend**: HTML5, Vanilla CSS, JavaScript
- **Backend**: Node.js, Express.js
- **Database**: Microsoft SQL Server (MSSQL)
- **Environment**: Dotenv for configuration

## 📁 File Structure

```text
FOIS Project 2/
├── backend/                # Server-side logic
│   ├── server.js           # Express API and routes
│   └── database.js         # MSSQL connection pool
├── database/               # Database files
│   ├── setup_db.js         # Database initialization script
│   ├── setup_db.sql        # SQL schema, seeds, procs, and views
│   └── library.db          # SQL Server database file
├── public/                 # Frontend assets
│   ├── index.html          # Main dashboard
│   ├── script.js           # UI logic and API calls
│   └── style.css           # Custom styling
├── tests/                  # Test scripts
│   └── test_db.js          # Database connection test
├── .env                    # Configuration (DB server, port, etc.)
└── package.json            # Node.js dependencies
```

## ⚙️ Setup and Installation

### 1. Prerequisites
- **Node.js** installed.
- **MS SQL Server** installed and running.
- **ODBC Driver 17** for SQL Server.

### 2. Install Dependencies
Run the following command in the project root:
```bash
npm install
```

### 3. Configure Environment
Create or edit the `.env` file in the root directory:
```env
DB_SERVER=.
DB_NAME=LibraryProjectDB
PORT=3000
# Leave User/Password empty for Windows Authentication
DB_USER=
DB_PASSWORD=
```

### 4. Initialize Database
Run the setup script from the project root to create the database, tables, stored procedures, and sample data:
```bash
node database/setup_db.js
# OR
npm run setup-db
```

### 5. Start the Application
Run the server from the project root:
```bash
node backend/server.js
# OR
npm start
```
The application will be available at `http://localhost:3000`.

## 📖 Usage

1. **Dashboard**: View active borrowings and system statistics.
2. **Books**: Add new books or search existing ones.
3. **Members**: Manage library users and check status.
4. **Transactions**: Borrow books by entering User ID and Book ID. Return books using the Transaction ID.



const express = require('express');
const cors = require('cors');
const { sql, pool, poolConnect } = require('./database');
const path = require('path');

const app = express();
const PORT = process.env.PORT || 3000;

app.use(cors());
app.use(express.json());
app.use(express.static(path.join(__dirname, '../public')));

// Middleware to ensure DB is connected
app.use(async (req, res, next) => {
    try {
        await poolConnect;
        next();
    } catch (err) {
        res.status(500).json({ error: "Database connection failed" });
    }
});

// ==========================================
// BOOKS MANAGEMENT
// ==========================================

// Get all books (with optional search)
app.get('/api/books', async (req, res) => {
    try {
        const { search } = req.query;
        let query = "SELECT * FROM Book";

        if (search) {
            query += " WHERE title LIKE @search OR isbn LIKE @search";
        }

        const request = pool.request();
        if (search) request.input('search', sql.VarChar, `%${search}%`);

        const result = await request.query(query);
        res.json(result.recordset);
    } catch (err) {
        res.status(500).json({ error: err.message });
    }
});

// Add a new book
app.post('/api/books', async (req, res) => {
    const { book_id, isbn, title, publication_year, language, number_of_pages, cost, location_shelf } = req.body;
    try {
        await pool.request()
            .input('book_id', sql.VarChar, book_id)
            .input('isbn', sql.VarChar, isbn)
            .input('title', sql.VarChar, title)
            .input('publication_year', sql.Int, publication_year)
            .input('language', sql.VarChar, language)
            .input('number_of_pages', sql.Int, number_of_pages)
            .input('cost', sql.Decimal(10, 2), cost)
            .input('location_shelf', sql.VarChar, location_shelf)
            .query(`INSERT INTO Book (book_id, isbn, title, publication_year, language, number_of_pages, cost, location_shelf) 
                    VALUES (@book_id, @isbn, @title, @publication_year, @language, @number_of_pages, @cost, @location_shelf)`);

        res.json({ message: "Book added successfully" });
    } catch (err) {
        res.status(500).json({ error: err.message });
    }
});

// Update a book
app.put('/api/books/:id', async (req, res) => {
    const { isbn, title, publication_year, language, number_of_pages, cost, location_shelf } = req.body;
    const { id } = req.params;
    try {
        await pool.request()
            .input('book_id', sql.VarChar, id)
            .input('isbn', sql.VarChar, isbn)
            .input('title', sql.VarChar, title)
            .input('publication_year', sql.Int, publication_year)
            .input('language', sql.VarChar, language)
            .input('number_of_pages', sql.Int, number_of_pages)
            .input('cost', sql.Decimal(10, 2), cost)
            .input('location_shelf', sql.VarChar, location_shelf)
            .query(`UPDATE Book SET isbn = @isbn, title = @title, publication_year = @publication_year, 
                    language = @language, number_of_pages = @number_of_pages, cost = @cost, 
                    location_shelf = @location_shelf WHERE book_id = @book_id`);

        res.json({ message: "Book updated successfully" });
    } catch (err) {
        res.status(500).json({ error: err.message });
    }
});

// Delete a book
app.delete('/api/books/:id', async (req, res) => {
    const { id } = req.params;
    try {
        await pool.request()
            .input('book_id', sql.VarChar, id)
            .query("DELETE FROM Book WHERE book_id = @book_id");
        res.json({ message: "Book deleted successfully" });
    } catch (err) {
        res.status(500).json({ error: err.message });
    }
});

// ==========================================
// MEMBERS / USERS MANAGEMENT
// ==========================================

// Get all users
app.get('/api/users', async (req, res) => {
    try {
        const result = await pool.request().query("SELECT * FROM [User]");
        res.json(result.recordset);
    } catch (err) {
        res.status(500).json({ error: err.message });
    }
});

// Add user
app.post('/api/users', async (req, res) => {
    const { user_id, first_name, last_name, email, membership_expiry_date } = req.body;
    try {
        await pool.request()
            .input('user_id', sql.VarChar, user_id)
            .input('first_name', sql.VarChar, first_name)
            .input('last_name', sql.VarChar, last_name)
            .input('email', sql.VarChar, email)
            .input('membership_expiry_date', sql.Date, membership_expiry_date)
            .query(`INSERT INTO [User] (user_id, first_name, last_name, email, membership_expiry_date)
                    VALUES (@user_id, @first_name, @last_name, @email, @membership_expiry_date)`);

        res.json({ message: "User added successfully" });
    } catch (err) {
        res.status(500).json({ error: err.message });
    }
});

// Update user
app.put('/api/users/:id', async (req, res) => {
    const { first_name, last_name, email, status } = req.body;
    const { id } = req.params;
    try {
        await pool.request()
            .input('user_id', sql.VarChar, id)
            .input('first_name', sql.VarChar, first_name)
            .input('last_name', sql.VarChar, last_name)
            .input('email', sql.VarChar, email)
            .input('status', sql.VarChar, status || 'active')
            .query(`UPDATE [User] SET first_name = @first_name, last_name = @last_name, 
                    email = @email, status = @status WHERE user_id = @user_id`);

        res.json({ message: "User updated successfully" });
    } catch (err) {
        res.status(500).json({ error: err.message });
    }
});

// Delete user
app.delete('/api/users/:id', async (req, res) => {
    const { id } = req.params;
    try {
        await pool.request()
            .input('user_id', sql.VarChar, id)
            .query("DELETE FROM [User] WHERE user_id = @user_id");
        res.json({ message: "User deleted successfully" });
    } catch (err) {
        res.status(500).json({ error: err.message });
    }
});

// Get all librarians
app.get('/api/librarians', async (req, res) => {
    try {
        const result = await pool.request().query("SELECT * FROM Librarian");
        res.json(result.recordset);
    } catch (err) {
        res.status(500).json({ error: err.message });
    }
});

// ==========================================
// TRANSACTIONS (Borrow / Return)
// ==========================================

// Borrow a book (Uses Stored Procedure sp_BorrowBook)
app.post('/api/borrow', async (req, res) => {
    const { user_id, book_id, librarian_id } = req.body;
    try {
        const result = await pool.request()
            .input('user_id', sql.VarChar, user_id)
            .input('book_id', sql.VarChar, book_id)
            .input('librarian_id', sql.VarChar, librarian_id)
            .execute('sp_BorrowBook');

        res.json({
            message: "Book borrowed successfully",
            details: result.recordset[0]
        });
    } catch (err) {
        res.status(500).json({ error: err.message });
    }
});

// Return a book (Uses Stored Procedure sp_ReturnBook)
app.post('/api/return', async (req, res) => {
    const { transaction_id, librarian_id, is_damaged } = req.body;
    try {
        const result = await pool.request()
            .input('transaction_id', sql.VarChar, transaction_id)
            .input('librarian_id', sql.VarChar, librarian_id)
            .input('is_damaged', sql.Bit, is_damaged ? 1 : 0)
            .execute('sp_ReturnBook');

        res.json({
            message: "Book returned successfully",
            details: result.recordset[0]
        });
    } catch (err) {
        res.status(500).json({ error: err.message });
    }
});

// ==========================================
// VIEWS & STATS
// ==========================================

// Get Active Borrowings
app.get('/api/borrowings/active', async (req, res) => {
    try {
        const result = await pool.request().query("SELECT * FROM vw_Active_Borrowings");
        res.json(result.recordset);
    } catch (err) {
        res.status(500).json({ error: err.message });
    }
});

// Get All Borrowings (with optional filter)
app.get('/api/borrowings', async (req, res) => {
    const { filter } = req.query;
    let query = `
        SELECT 
            bt.transaction_id,
            u.first_name + ' ' + u.last_name AS user_name,
            b.title AS book_title,
            bt.borrow_date,
            bt.due_date,
            bt.return_date,
            bt.status
        FROM Borrow_Transaction bt
        JOIN [User] u ON bt.member_id = u.user_id
        JOIN Book b ON bt.resource_id = b.book_id
    `;

    if (filter === 'active') {
        query += " WHERE bt.status = 'borrowed'";
    } else if (filter === 'overdue') {
        query += " WHERE bt.status = 'borrowed' AND bt.due_date < CAST(GETDATE() AS DATE)";
    }

    query += " ORDER BY bt.borrow_date DESC";

    try {
        const result = await pool.request().query(query);
        res.json(result.recordset);
    } catch (err) {
        res.status(500).json({ error: err.message });
    }
});

// Get Overdue Items
app.get('/api/borrowings/overdue', async (req, res) => {
    try {
        const result = await pool.request().query("SELECT * FROM vw_Overdue_Items");
        res.json(result.recordset);
    } catch (err) {
        res.status(500).json({ error: err.message });
    }
});

app.listen(PORT, () => {
    console.log(`Server running at http://localhost:${PORT}`);
});

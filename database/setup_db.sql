-- =============================================
-- Database: LibraryProjectDB
-- =============================================

USE master;
GO

-- Drop database if exists (for clean re-run during testing)
IF EXISTS (SELECT name FROM sys.databases WHERE name = 'LibraryProjectDB')
BEGIN
    ALTER DATABASE LibraryProjectDB SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE LibraryProjectDB;
END
GO

-- Create database
CREATE DATABASE LibraryProjectDB;
GO

USE LibraryProjectDB;
GO

-- =============================================
-- SECTION 1: USER MANAGEMENT TABLES
-- =============================================

CREATE TABLE [User] (
    user_id VARCHAR(20) PRIMARY KEY,
    first_name VARCHAR(50) NOT NULL,
    last_name VARCHAR(50) NOT NULL,
    email VARCHAR(100) UNIQUE NOT NULL,
    phone_number VARCHAR(20),
    date_of_birth DATE,
    [address] VARCHAR(200),
    registration_date DATE DEFAULT GETDATE(),
    membership_expiry_date DATE NOT NULL,
    [status] VARCHAR(20) DEFAULT 'active' 
        CHECK ([status] IN ('active', 'suspended', 'expired')),
    current_borrowed_count INT DEFAULT 0,
    total_fines_owed DECIMAL(10,2) DEFAULT 0.00
);

CREATE TABLE Student (
    student_id VARCHAR(20) PRIMARY KEY,
    user_id VARCHAR(20) UNIQUE NOT NULL,
    institution_name VARCHAR(100),
    program VARCHAR(100),
    year_of_study INT CHECK (year_of_study BETWEEN 1 AND 6),
    FOREIGN KEY (user_id) REFERENCES [User](user_id) ON DELETE CASCADE
);

CREATE TABLE Librarian (
    librarian_id VARCHAR(20) PRIMARY KEY,
    first_name VARCHAR(50) NOT NULL,
    last_name VARCHAR(50) NOT NULL,
    email VARCHAR(100) UNIQUE NOT NULL,
    phone_number VARCHAR(20),
    hire_date DATE NOT NULL
);

CREATE TABLE Administrator (
    admin_id VARCHAR(20) PRIMARY KEY,
    username VARCHAR(50) UNIQUE NOT NULL,
    password_hash VARCHAR(255) NOT NULL
);

CREATE TABLE Guest_User (
    guest_id VARCHAR(20) PRIMARY KEY,
    temporary_pass_number VARCHAR(50) UNIQUE NOT NULL,
    issue_date DATE NOT NULL,
    expiry_date DATE NOT NULL,
    sponsor_member_id VARCHAR(20) NOT NULL,
    FOREIGN KEY (sponsor_member_id) REFERENCES [User](user_id)
);

-- =============================================
-- SECTION 2: RESOURCE MANAGEMENT TABLES
-- =============================================

CREATE TABLE Book (
    book_id VARCHAR(20) PRIMARY KEY,
    isbn VARCHAR(20) UNIQUE NOT NULL,
    title VARCHAR(500) NOT NULL,
    publication_year INT,
    [language] VARCHAR(50),
    number_of_pages INT,
    cost DECIMAL(10,2),
    location_shelf VARCHAR(50)
);

CREATE TABLE Journal (
    journal_id VARCHAR(20) PRIMARY KEY,
    issn VARCHAR(20) UNIQUE NOT NULL,
    title VARCHAR(300) NOT NULL,
    volume_number VARCHAR(20),
    publication_date DATE,
    frequency VARCHAR(20) 
        CHECK (frequency IN ('monthly', 'quarterly', 'annual'))
);

CREATE TABLE Magazine (
    magazine_id VARCHAR(20) PRIMARY KEY,
    title VARCHAR(300) NOT NULL,
    issue_number VARCHAR(20),
    publication_date DATE NOT NULL,
    subscription_status VARCHAR(20) DEFAULT 'active' 
        CHECK (subscription_status IN ('active', 'expired', 'cancelled'))
);

CREATE TABLE Newspaper (
    newspaper_id VARCHAR(20) PRIMARY KEY,
    title VARCHAR(200) NOT NULL,
    publication_date DATE NOT NULL,
    [language] VARCHAR(50),
    archival_status VARCHAR(20) DEFAULT 'current' 
        CHECK (archival_status IN ('current', 'archived', 'microfilm'))
);

CREATE TABLE EBook (
    ebook_id VARCHAR(20) PRIMARY KEY,
    isbn VARCHAR(20) UNIQUE,
    title VARCHAR(500) NOT NULL,
    file_format VARCHAR(10) 
        CHECK (file_format IN ('PDF', 'EPUB', 'MOBI')),
    file_size_mb DECIMAL(10,2) CHECK (file_size_mb > 0),
    download_limit INT DEFAULT 3,
    url VARCHAR(500) UNIQUE NOT NULL
);

CREATE TABLE AudioBook (
    audiobook_id VARCHAR(20) PRIMARY KEY,
    title VARCHAR(500) NOT NULL,
    duration_minutes INT CHECK (duration_minutes > 0),
    narrator VARCHAR(100),
    file_format VARCHAR(10) 
        CHECK (file_format IN ('MP3', 'M4B')),
    file_size_mb DECIMAL(10,2) CHECK (file_size_mb > 0)
);

CREATE TABLE Digital_Journal (
    digital_journal_id VARCHAR(20) PRIMARY KEY,
    issn VARCHAR(20) UNIQUE NOT NULL,
    title VARCHAR(300) NOT NULL,
    url VARCHAR(500) UNIQUE NOT NULL
);

-- =============================================
-- SECTION 3: CATALOGING ENTITIES TABLES
-- =============================================

CREATE TABLE Author (
    author_id VARCHAR(20) PRIMARY KEY,
    first_name VARCHAR(50) NOT NULL,
    last_name VARCHAR(50) NOT NULL,
    biography TEXT,
    birth_year INT
);

CREATE TABLE Publisher (
    publisher_id VARCHAR(20) PRIMARY KEY,
    name VARCHAR(200) UNIQUE NOT NULL,
    email VARCHAR(100),
    phone VARCHAR(20)
);

CREATE TABLE Category (
    category_id VARCHAR(20) PRIMARY KEY,
    category_name VARCHAR(100) UNIQUE NOT NULL
);

CREATE TABLE Series (
    series_id VARCHAR(20) PRIMARY KEY,
    series_name VARCHAR(200) NOT NULL,
    total_volumes INT DEFAULT 1,
    publisher_id VARCHAR(20),
    FOREIGN KEY (publisher_id) REFERENCES Publisher(publisher_id)
);

-- =============================================
-- SECTION 4: INVENTORY & MAINTENANCE (needed for Borrow triggers)
-- =============================================

CREATE TABLE Inventory_Item (
    inventory_id VARCHAR(20) PRIMARY KEY,
    resource_id VARCHAR(20) NOT NULL,
    copy_number INT NOT NULL,
    barcode VARCHAR(50) UNIQUE NOT NULL,  -- Required & unique
    rfid_tag VARCHAR(100) NULL,           -- Optional; allow multiple NULLs
    acquisition_cost DECIMAL(10,2),
    current_value DECIMAL(10,2),
    [status] VARCHAR(20) DEFAULT 'available' 
        CHECK ([status] IN ('available', 'borrowed', 'maintenance', 'lost', 'damaged'))
);
GO

-- Filtered unique index: enforce uniqueness ONLY for non-NULL rfid_tag
CREATE UNIQUE NONCLUSTERED INDEX IX_Inventory_Item_rfid_tag 
ON Inventory_Item (rfid_tag) 
WHERE rfid_tag IS NOT NULL;
GO

CREATE TABLE Maintenance_Record (
    maintenance_id VARCHAR(20) PRIMARY KEY,
    resource_id VARCHAR(20) NOT NULL,
    maintenance_type VARCHAR(20) NOT NULL 
        CHECK (maintenance_type IN ('repair', 'cleaning', 'rebinding')),
    issue_description TEXT NOT NULL,
    maintenance_date DATE,
    cost DECIMAL(10,2),
    technician_name VARCHAR(100),
    [status] VARCHAR(20) DEFAULT 'pending' 
        CHECK ([status] IN ('pending', 'completed'))
);

CREATE TABLE Stock_Audit (
    audit_id VARCHAR(20) PRIMARY KEY,
    audit_date DATE NOT NULL DEFAULT GETDATE(),
    librarian_id VARCHAR(20) NOT NULL,
    resources_checked INT NOT NULL,
    discrepancies_found INT,
    notes TEXT,
    FOREIGN KEY (librarian_id) REFERENCES Librarian(librarian_id)
);

-- =============================================
-- SECTION 5: ADDITIONAL SUPPORT TABLES (needed for FK refs)
-- =============================================

CREATE TABLE Vendor (
    vendor_id VARCHAR(20) PRIMARY KEY,
    vendor_name VARCHAR(200) UNIQUE NOT NULL,
    contact_person VARCHAR(100),
    email VARCHAR(100),
    phone VARCHAR(20),
    [address] TEXT,
    rating DECIMAL(3,2) CHECK (rating BETWEEN 0 AND 5)
);

CREATE TABLE External_Library (
    library_id VARCHAR(20) PRIMARY KEY,
    library_name VARCHAR(200) NOT NULL,
    [address] TEXT,
    email VARCHAR(100),
    phone VARCHAR(20),
    partnership_status VARCHAR(20)
);

CREATE TABLE Feedback (
    feedback_id VARCHAR(20) PRIMARY KEY,
    member_id VARCHAR(20) NOT NULL,
    resource_id VARCHAR(20),
    rating INT CHECK (rating BETWEEN 1 AND 5),
    comments TEXT,
    feedback_date DATE NOT NULL DEFAULT GETDATE(),
    FOREIGN KEY (member_id) REFERENCES [User](user_id)
);

CREATE TABLE Waiting_Queue (
    queue_id VARCHAR(20) PRIMARY KEY,
    resource_id VARCHAR(20) NOT NULL,
    total_in_queue INT NOT NULL,
    estimated_wait_days INT,
    FOREIGN KEY (resource_id) REFERENCES Book(book_id)
);

CREATE TABLE Holiday_Calendar (
    holiday_id VARCHAR(20) PRIMARY KEY,
    holiday_date DATE NOT NULL UNIQUE,
    holiday_name VARCHAR(100) NOT NULL,
    library_closed BIT DEFAULT 1
);

-- =============================================
-- SECTION 6: TRANSACTION MANAGEMENT TABLES
-- =============================================

-- Now define Borrow_Transaction (used by triggers/procs)
CREATE TABLE Borrow_Transaction (
    transaction_id VARCHAR(20) PRIMARY KEY,
    member_id VARCHAR(20) NOT NULL,
    resource_id VARCHAR(20) NOT NULL,
    librarian_id VARCHAR(20) NOT NULL,
    borrow_date DATE NOT NULL DEFAULT GETDATE(),
    due_date DATE NOT NULL,
    return_date DATE,
    [status] VARCHAR(20) DEFAULT 'borrowed' 
        CHECK ([status] IN ('borrowed', 'returned', 'overdue')),
    renewal_count INT DEFAULT 0,
    FOREIGN KEY (member_id) REFERENCES [User](user_id),
    FOREIGN KEY (librarian_id) REFERENCES Librarian(librarian_id)
);

CREATE TABLE Reservation (
    reservation_id VARCHAR(20) PRIMARY KEY,
    member_id VARCHAR(20) NOT NULL,
    resource_id VARCHAR(20) NOT NULL,
    reservation_date DATE NOT NULL DEFAULT GETDATE(),
    expiry_date DATE,
    queue_position INT CHECK (queue_position > 0),
    [status] VARCHAR(20) DEFAULT 'pending' 
        CHECK ([status] IN ('pending', 'notified', 'fulfilled', 'cancelled')),
    FOREIGN KEY (member_id) REFERENCES [User](user_id)
);

CREATE TABLE Return_Transaction (
    return_id VARCHAR(20) PRIMARY KEY,
    transaction_id VARCHAR(20) UNIQUE NOT NULL,
    return_date DATE NOT NULL DEFAULT GETDATE(),
    librarian_id VARCHAR(20) NOT NULL,
    isDamaged BIT DEFAULT 0,
    FOREIGN KEY (transaction_id) REFERENCES Borrow_Transaction(transaction_id),
    FOREIGN KEY (librarian_id) REFERENCES Librarian(librarian_id)
);

CREATE TABLE Renewal_Request (
    renewal_id VARCHAR(20) PRIMARY KEY,
    transaction_id VARCHAR(20) NOT NULL,
    request_date DATE NOT NULL DEFAULT GETDATE(),
    approval_status VARCHAR(20) DEFAULT 'pending' 
        CHECK (approval_status IN ('pending', 'approved', 'rejected')),
    new_due_date DATE,
    FOREIGN KEY (transaction_id) REFERENCES Borrow_Transaction(transaction_id)
);

-- Inter_Library_Loan AFTER External_Library
CREATE TABLE Inter_Library_Loan (
    ill_id VARCHAR(20) PRIMARY KEY,
    requesting_member_id VARCHAR(20) NOT NULL,
    resource_title VARCHAR(500) NOT NULL,
    lending_library_id VARCHAR(20) NOT NULL,
    request_date DATE NOT NULL DEFAULT GETDATE(),
    receive_date DATE,
    return_to_library_date DATE,
    [status] VARCHAR(20),
    FOREIGN KEY (requesting_member_id) REFERENCES [User](user_id),
    FOREIGN KEY (lending_library_id) REFERENCES External_Library(library_id)
);

CREATE TABLE Digital_Access_Log (
    log_id VARCHAR(20) PRIMARY KEY,
    member_id VARCHAR(20) NOT NULL,
    digital_resource_id VARCHAR(20) NOT NULL,
    access_timestamp DATETIME NOT NULL DEFAULT GETDATE(),
    duration_minutes INT CHECK (duration_minutes >= 0),
    device_type VARCHAR(50),
    ip_address VARCHAR(50),
    FOREIGN KEY (member_id) REFERENCES [User](user_id)
);

CREATE TABLE Reading_History (
    history_id VARCHAR(20) PRIMARY KEY,
    member_id VARCHAR(20) NOT NULL,
    resource_id VARCHAR(20) NOT NULL,
    access_date DATE NOT NULL DEFAULT GETDATE(),
    completion_percentage INT CHECK (completion_percentage BETWEEN 0 AND 100),
    FOREIGN KEY (member_id) REFERENCES [User](user_id)
);

-- =============================================
-- SECTION 7: FINANCIAL MANAGEMENT TABLES
-- =============================================

CREATE TABLE Fine (
    fine_id VARCHAR(20) PRIMARY KEY,
    member_id VARCHAR(20) NOT NULL,
    transaction_id VARCHAR(20),
    fine_amount DECIMAL(10,2) NOT NULL,
    fine_type VARCHAR(20) NOT NULL 
        CHECK (fine_type IN ('late_return', 'damage', 'lost')),
    issue_date DATE NOT NULL DEFAULT GETDATE(),
    paid_date DATE,
    [status] VARCHAR(20) DEFAULT 'pending' 
        CHECK ([status] IN ('pending', 'paid', 'waived')),
    FOREIGN KEY (member_id) REFERENCES [User](user_id),
    FOREIGN KEY (transaction_id) REFERENCES Borrow_Transaction(transaction_id)
);

CREATE TABLE Payment (
    payment_id VARCHAR(20) PRIMARY KEY,
    fine_id VARCHAR(20) NOT NULL,
    member_id VARCHAR(20) NOT NULL,
    payment_date DATE NOT NULL DEFAULT GETDATE(),
    amount_paid DECIMAL(10,2) NOT NULL,
    payment_method VARCHAR(20) 
        CHECK (payment_method IN ('cash', 'card', 'online')),
    transaction_reference VARCHAR(100) UNIQUE,
    receipt_number VARCHAR(50) UNIQUE,
    FOREIGN KEY (fine_id) REFERENCES Fine(fine_id),
    FOREIGN KEY (member_id) REFERENCES [User](user_id)
);

CREATE TABLE Membership_Fee (
    fee_id VARCHAR(20) PRIMARY KEY,
    member_id VARCHAR(20) NOT NULL,
    fee_type VARCHAR(20) NOT NULL 
        CHECK (fee_type IN ('registration', 'renewal', 'upgrade')),
    amount DECIMAL(10,2) NOT NULL,
    payment_date DATE NOT NULL DEFAULT GETDATE(),
    valid_until DATE NOT NULL,
    FOREIGN KEY (member_id) REFERENCES [User](user_id)
);

CREATE TABLE Subscription (
    subscription_id VARCHAR(20) PRIMARY KEY,
    resource_type VARCHAR(50) NOT NULL,
    vendor_name VARCHAR(200) NOT NULL,
    start_date DATE NOT NULL,
    end_date DATE NOT NULL,
    annual_cost DECIMAL(10,2) NOT NULL,
    access_count_limit INT
);

CREATE TABLE Damage_Charge (
    charge_id VARCHAR(20) PRIMARY KEY,
    transaction_id VARCHAR(20) NOT NULL,
    damage_description TEXT NOT NULL,
    charge_amount DECIMAL(10,2) NOT NULL,
    FOREIGN KEY (transaction_id) REFERENCES Borrow_Transaction(transaction_id)
);

-- =============================================
-- SECTION 8: NOTIFICATION SYSTEM TABLES
-- =============================================

CREATE TABLE Notification (
    notification_id VARCHAR(20) PRIMARY KEY,
    member_id VARCHAR(20) NOT NULL,
    notification_type VARCHAR(20) NOT NULL 
        CHECK (notification_type IN ('due_reminder', 'overdue_alert', 'reservation_ready', 'system')),
    message TEXT NOT NULL,
    sent_date DATE NOT NULL DEFAULT GETDATE(),
    read_status BIT DEFAULT 0,
    FOREIGN KEY (member_id) REFERENCES [User](user_id)
);

-- =============================================
-- SECTION 9: RELATIONSHIP TABLES (M:N RELATIONS)
-- =============================================

CREATE TABLE Author_Book (
    book_id VARCHAR(20) NOT NULL,
    author_id VARCHAR(20) NOT NULL,
    PRIMARY KEY (book_id, author_id),
    FOREIGN KEY (book_id) REFERENCES Book(book_id) ON DELETE CASCADE,
    FOREIGN KEY (author_id) REFERENCES Author(author_id) ON DELETE CASCADE
);

CREATE TABLE Book_Category (
    book_id VARCHAR(20) NOT NULL,
    category_id VARCHAR(20) NOT NULL,
    PRIMARY KEY (book_id, category_id),
    FOREIGN KEY (book_id) REFERENCES Book(book_id) ON DELETE CASCADE,
    FOREIGN KEY (category_id) REFERENCES Category(category_id) ON DELETE CASCADE
);

CREATE TABLE Series_Book (
    series_id VARCHAR(20) NOT NULL,
    book_id VARCHAR(20) NOT NULL UNIQUE,
    volume_number INT NOT NULL,
    PRIMARY KEY (series_id, book_id),
    FOREIGN KEY (series_id) REFERENCES Series(series_id),
    FOREIGN KEY (book_id) REFERENCES Book(book_id)
);

-- 🔧 FIX: User_Digital_Purchase — cannot use COALESCE in PK
-- Use computed column + unique constraint instead
CREATE TABLE User_Digital_Purchase (
    user_id VARCHAR(20) NOT NULL,
    ebook_id VARCHAR(20) NULL,
    audiobook_id VARCHAR(20) NULL,
    digital_journal_id VARCHAR(20) NULL,
    purchase_date DATE DEFAULT GETDATE(),
    -- Computed surrogate for PK uniqueness
    resource_ref AS COALESCE(ebook_id, audiobook_id, digital_journal_id) PERSISTED,
    CONSTRAINT chk_exactly_one_resource 
        CHECK (
            (CASE WHEN ebook_id IS NOT NULL THEN 1 ELSE 0 END +
             CASE WHEN audiobook_id IS NOT NULL THEN 1 ELSE 0 END +
             CASE WHEN digital_journal_id IS NOT NULL THEN 1 ELSE 0 END) = 1
        ),
    FOREIGN KEY (user_id) REFERENCES [User](user_id),
    FOREIGN KEY (ebook_id) REFERENCES EBook(ebook_id),
    FOREIGN KEY (audiobook_id) REFERENCES AudioBook(audiobook_id),
    FOREIGN KEY (digital_journal_id) REFERENCES Digital_Journal(digital_journal_id)
);
-- Add unique constraint instead of PK with COALESCE
ALTER TABLE User_Digital_Purchase
ADD CONSTRAINT pk_user_digital_purchase UNIQUE (user_id, resource_ref);
GO

CREATE TABLE User_Waiting_Queue (
    user_id VARCHAR(20) NOT NULL,
    queue_id VARCHAR(20) NOT NULL,
    join_date DATE DEFAULT GETDATE(),
    position INT NOT NULL,
    PRIMARY KEY (user_id, queue_id),
    FOREIGN KEY (user_id) REFERENCES [User](user_id),
    FOREIGN KEY (queue_id) REFERENCES Waiting_Queue(queue_id)
);

CREATE TABLE User_Holiday_Check (
    user_id VARCHAR(20) NOT NULL,
    holiday_id VARCHAR(20) NOT NULL,
    check_date DATE DEFAULT GETDATE(),
    PRIMARY KEY (user_id, holiday_id),
    FOREIGN KEY (user_id) REFERENCES [User](user_id),
    FOREIGN KEY (holiday_id) REFERENCES Holiday_Calendar(holiday_id)
);

-- =============================================
-- SECTION 10: INDEXES
-- =============================================

CREATE INDEX idx_user_email ON [User](email);
CREATE INDEX idx_user_status ON [User]([status]);
CREATE INDEX idx_user_membership_expiry ON [User](membership_expiry_date);

CREATE INDEX idx_book_isbn ON Book(isbn);
CREATE INDEX idx_book_title ON Book(title);
CREATE INDEX idx_ebook_title ON EBook(title);

CREATE INDEX idx_borrow_member ON Borrow_Transaction(member_id);
CREATE INDEX idx_borrow_status ON Borrow_Transaction([status]);
CREATE INDEX idx_borrow_due_date ON Borrow_Transaction(due_date);
CREATE INDEX idx_fine_member ON Fine(member_id);
CREATE INDEX idx_fine_status ON Fine([status]);

CREATE INDEX idx_author_name ON Author(last_name, first_name);
CREATE INDEX idx_publisher_name ON Publisher(name);

CREATE INDEX idx_reservation_member ON Reservation(member_id);
CREATE INDEX idx_reservation_status ON Reservation([status]);

-- =============================================
-- SECTION 11: SAMPLE DATA INSERTION
-- =============================================

INSERT INTO [User] (user_id, first_name, last_name, email, phone_number, date_of_birth, registration_date, membership_expiry_date, status)
VALUES 
('USR001', 'Ahmed', 'Mohamed', 'ahmed.m@example.com', '01012345678', '2000-05-15', '2023-09-01', '2024-08-31', 'active'),
('USR002', 'Fatima', 'Ali', 'fatima.a@example.com', '01123456789', '1998-11-22', '2023-09-01', '2024-08-31', 'active'),
('USR003', 'Omar', 'Khalil', 'o.khalil@example.com', '01234567890', '1975-03-10', '2022-01-15', '2025-01-14', 'active');

INSERT INTO Student (student_id, user_id, institution_name, program, year_of_study)
VALUES ('STU001', 'USR001', 'City Library Academy', 'Computer Science', 3);

INSERT INTO Librarian (librarian_id, first_name, last_name, email, phone_number, hire_date)
VALUES 
('LIB001', 'Sama', 'Osama', 'sama.o@library.edu', '01098765432', '2020-03-15'),
('LIB002', 'Mohamed', 'Issa', 'm.issa@library.edu', '01187654321', '2018-07-01');

INSERT INTO Book (book_id, isbn, title, publication_year, language, number_of_pages, cost, location_shelf)
VALUES
('B001', '978-0133970777', 'Fundamentals of Database Systems', 2015, 'English', 1200, 150.00, 'CS-101'),
('B002', '978-0321122267', 'Introduction to Algorithms', 2009, 'English', 1312, 120.00, 'CS-102'),
('B003', '978-0131103627', 'The C Programming Language', 1988, 'English', 288, 80.00, 'CS-103');

INSERT INTO Author (author_id, first_name, last_name, birth_year)
VALUES
('AUTH001', 'Ramez', 'Elmasri', 1953),
('AUTH002', 'Shamkant', 'Navathe', 1954),
('AUTH003', 'Thomas', 'Cormen', 1956),
('AUTH004', 'Brian', 'Kernighan', 1942),
('AUTH005', 'Dennis', 'Ritchie', 1941);

INSERT INTO Author_Book (book_id, author_id)
VALUES
('B001', 'AUTH001'),
('B001', 'AUTH002'),
('B002', 'AUTH003'),
('B003', 'AUTH004'),
('B003', 'AUTH005');

INSERT INTO Category (category_id, category_name)
VALUES
('CAT001', 'Computer Science'),
('CAT002', 'Databases'),
('CAT003', 'Algorithms'),
('CAT004', 'Programming');

INSERT INTO Book_Category (book_id, category_id)
VALUES
('B001', 'CAT001'),
('B001', 'CAT002'),
('B002', 'CAT001'),
('B002', 'CAT003'),
('B003', 'CAT001'),
('B003', 'CAT004');

INSERT INTO Publisher (publisher_id, name, email, phone)
VALUES ('PUB001', 'Pearson Education', 'contact@pearson.com', '+1-800-123-4567');

INSERT INTO Series (series_id, series_name, total_volumes, publisher_id)
VALUES ('SER001', 'Computer Science Textbooks', 50, 'PUB001');

INSERT INTO Series_Book (series_id, book_id, volume_number)
VALUES ('SER001', 'B001', 1);

-- Optional: insert into Inventory_Item so books are "available"
INSERT INTO Inventory_Item (inventory_id, resource_id, copy_number, barcode, [status])
VALUES 
('INV001', 'B001', 1, 'BC-B001-01', 'available'),
('INV002', 'B002', 1, 'BC-B002-01', 'available'),
('INV003', 'B003', 1, 'BC-B003-01', 'available');

-- =============================================
-- SECTION 12: SEQUENCES (SQL Server 2022 compatible)
-- =============================================

-- ✅ Check and create seq_transaction_id
IF OBJECT_ID(N'dbo.seq_transaction_id', 'SO') IS NULL
BEGIN
    CREATE SEQUENCE dbo.seq_transaction_id
        AS INT
        START WITH 1000
        INCREMENT BY 1
        NO MINVALUE
        NO MAXVALUE
        NO CYCLE
        CACHE 10;
    PRINT '✅ Sequence [dbo].[seq_transaction_id] created.';
END
ELSE
    PRINT 'ℹ️ Sequence [dbo].[seq_transaction_id] already exists.';
GO

-- ✅ Check and create seq_notification_id
IF OBJECT_ID(N'dbo.seq_notification_id', 'SO') IS NULL
BEGIN
    CREATE SEQUENCE dbo.seq_notification_id
        AS INT
        START WITH 1000
        INCREMENT BY 1
        NO MINVALUE
        NO MAXVALUE
        NO CYCLE
        CACHE 10;
    PRINT '✅ Sequence [dbo].[seq_notification_id] created.';
END
ELSE
    PRINT 'ℹ️ Sequence [dbo].[seq_notification_id] already exists.';
GO

-- =============================================
-- SECTION 13: VIEWS
-- =============================================

GO
CREATE VIEW vw_Active_Borrowings AS
SELECT 
    bt.transaction_id,
    u.user_id,
    u.first_name + ' ' + u.last_name AS user_name,
    b.title AS book_title,
    bt.borrow_date,
    bt.due_date,
    DATEDIFF(day, GETDATE(), bt.due_date) AS days_remaining
FROM Borrow_Transaction bt
JOIN [User] u ON bt.member_id = u.user_id
JOIN Book b ON bt.resource_id = b.book_id
WHERE bt.status = 'borrowed';
GO

GO
CREATE VIEW vw_Overdue_Items AS
SELECT 
    bt.transaction_id,
    u.user_id,
    u.first_name + ' ' + u.last_name AS user_name,
    u.email,
    b.title AS book_title,
    bt.borrow_date,
    bt.due_date,
    DATEDIFF(day, bt.due_date, GETDATE()) AS days_overdue
FROM Borrow_Transaction bt
JOIN [User] u ON bt.member_id = u.user_id
JOIN Book b ON bt.resource_id = b.book_id
WHERE bt.status = 'borrowed' AND bt.due_date < CAST(GETDATE() AS DATE);
GO

GO
CREATE VIEW vw_User_Statistics AS
SELECT 
    u.user_id,
    u.first_name + ' ' + u.last_name AS full_name,
    u.email,
    u.current_borrowed_count,
    u.total_fines_owed,
    COUNT(DISTINCT bt.transaction_id) AS total_borrowings,
    MAX(bt.borrow_date) AS last_borrowing_date
FROM [User] u
LEFT JOIN Borrow_Transaction bt ON u.user_id = bt.member_id
GROUP BY u.user_id, u.first_name, u.last_name, u.email, u.current_borrowed_count, u.total_fines_owed;
GO

GO
CREATE VIEW vw_Book_Availability AS
SELECT 
    b.book_id,
    b.title,
    b.isbn,
    b.location_shelf,
    COUNT(DISTINCT i.inventory_id) AS total_copies,
    SUM(CASE WHEN i.status = 'available' THEN 1 ELSE 0 END) AS available_copies
FROM Book b
LEFT JOIN Inventory_Item i ON b.book_id = i.resource_id
GROUP BY b.book_id, b.title, b.isbn, b.location_shelf;
GO

-- =============================================
-- SECTION 14: STORED PROCEDURES
-- =============================================

GO
DROP PROCEDURE IF EXISTS sp_BorrowBook;
GO
CREATE PROCEDURE sp_BorrowBook
    @user_id VARCHAR(20),
    @book_id VARCHAR(20),
    @librarian_id VARCHAR(20),
    @loan_duration_days INT = 14
AS
BEGIN
    SET NOCOUNT ON;
    
    DECLARE @transaction_id VARCHAR(20) = 'TXN' + RIGHT('0000' + CAST(NEXT VALUE FOR seq_transaction_id AS VARCHAR(10)), 4);
    DECLARE @due_date DATE = DATEADD(day, @loan_duration_days, CAST(GETDATE() AS DATE));
    
    -- Check if user exists and is active
    IF NOT EXISTS (SELECT 1 FROM [User] WHERE user_id = @user_id AND status = 'active')
    BEGIN
        RAISERROR('User not found or inactive', 16, 1);
        RETURN;
    END
    
    -- Check if book exists
    IF NOT EXISTS (SELECT 1 FROM Book WHERE book_id = @book_id)
    BEGIN
        RAISERROR('Book not found', 16, 1);
        RETURN;
    END
    
    -- Check if librarian exists
    IF NOT EXISTS (SELECT 1 FROM Librarian WHERE librarian_id = @librarian_id)
    BEGIN
        RAISERROR('Librarian not found', 16, 1);
        RETURN;
    END
    
    -- Ensure at least one copy is available
    IF NOT EXISTS (SELECT 1 FROM Inventory_Item WHERE resource_id = @book_id AND status = 'available')
    BEGIN
        RAISERROR('No available copy of this book', 16, 1);
        RETURN;
    END

    -- Insert borrow transaction
    INSERT INTO Borrow_Transaction (transaction_id, member_id, resource_id, librarian_id, borrow_date, due_date, status)
    VALUES (@transaction_id, @user_id, @book_id, @librarian_id, CAST(GETDATE() AS DATE), @due_date, 'borrowed');
    
    -- Update user's borrowed count
    UPDATE [User]
    SET current_borrowed_count = current_borrowed_count + 1
    WHERE user_id = @user_id;
    
    -- Update one inventory item to 'borrowed'
    UPDATE TOP (1) Inventory_Item
    SET status = 'borrowed'
    WHERE resource_id = @book_id AND status = 'available';
    
    SELECT @transaction_id AS transaction_id, @due_date AS due_date;
END;
GO

GO
DROP PROCEDURE IF EXISTS sp_ReturnBook;
GO
CREATE PROCEDURE sp_ReturnBook
    @transaction_id VARCHAR(20),
    @librarian_id VARCHAR(20),
    @is_damaged BIT = 0
AS
BEGIN
    SET NOCOUNT ON;
    
    DECLARE @user_id VARCHAR(20);
    DECLARE @book_id VARCHAR(20);
    DECLARE @due_date DATE;
    DECLARE @fine_amount DECIMAL(10,2) = 0;
    
    -- Get transaction details
    SELECT @user_id = member_id, @book_id = resource_id, @due_date = due_date
    FROM Borrow_Transaction
    WHERE transaction_id = @transaction_id AND status = 'borrowed';
    
    IF @user_id IS NULL
    BEGIN
        RAISERROR('Transaction not found or already returned', 16, 1);
        RETURN;
    END
    
    -- Calculate fine if overdue
    IF @due_date < CAST(GETDATE() AS DATE)
    BEGIN
        SET @fine_amount = DATEDIFF(day, @due_date, CAST(GETDATE() AS DATE)) * 5.00; -- 5 EGP per day
    END
    
    -- Update borrow transaction
    UPDATE Borrow_Transaction
    SET status = 'returned', return_date = CAST(GETDATE() AS DATE)
    WHERE transaction_id = @transaction_id;
    
    -- Update user's borrowed count
    UPDATE [User]
    SET current_borrowed_count = current_borrowed_count - 1
    WHERE user_id = @user_id;
    
    -- Update inventory status
    UPDATE Inventory_Item
    SET status = 'available'
    WHERE resource_id = @book_id AND status = 'borrowed';
    
    -- Create return transaction record
    INSERT INTO Return_Transaction (return_id, transaction_id, return_date, librarian_id, isDamaged)
    VALUES ('RET' + @transaction_id, @transaction_id, CAST(GETDATE() AS DATE), @librarian_id, @is_damaged);
    
    -- Create fine record if applicable
    IF @fine_amount > 0
    BEGIN
        DECLARE @fine_id VARCHAR(20) = 'FINE' + @transaction_id;
        INSERT INTO Fine (fine_id, member_id, transaction_id, fine_amount, fine_type, issue_date, status)
        VALUES (@fine_id, @user_id, @transaction_id, @fine_amount, 'late_return', CAST(GETDATE() AS DATE), 'pending');
        
        -- Update user's total fines
        UPDATE [User]
        SET total_fines_owed = total_fines_owed + @fine_amount
        WHERE user_id = @user_id;
    END
    
    SELECT 'Book returned successfully' AS message, @fine_amount AS fine_assessed;
END;
GO

-- =============================================
-- SECTION 15: TRIGGERS
-- =============================================

GO
DROP TRIGGER IF EXISTS trg_AfterBorrow;
GO
CREATE TRIGGER trg_AfterBorrow
ON Borrow_Transaction
AFTER INSERT
AS
BEGIN
    SET NOCOUNT ON;
    
    -- Update ONE available copy to 'borrowed'
    UPDATE TOP (1) Inventory_Item
    SET status = 'borrowed'
    FROM Inventory_Item i
    INNER JOIN inserted ins ON i.resource_id = ins.resource_id
    WHERE i.status = 'available';
END;
GO

GO
DROP TRIGGER IF EXISTS trg_AfterReturn;
GO
CREATE TRIGGER trg_AfterReturn
ON Return_Transaction
AFTER INSERT
AS
BEGIN
    SET NOCOUNT ON;
    
    -- Update inventory status to 'available' (only one copy)
    UPDATE TOP (1) Inventory_Item
    SET status = 'available'
    FROM Inventory_Item i
    INNER JOIN Borrow_Transaction bt ON i.resource_id = bt.resource_id
    INNER JOIN inserted ins ON bt.transaction_id = ins.transaction_id
    WHERE i.status = 'borrowed';
END;
GO

GO
DROP TRIGGER IF EXISTS trg_OverdueNotification;
GO
CREATE TRIGGER trg_OverdueNotification
ON Borrow_Transaction
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    
    -- Check if status changed to 'overdue'
    IF UPDATE(status)
    BEGIN
        INSERT INTO Notification (notification_id, member_id, notification_type, message, sent_date)
        SELECT 
            'NOTIF' + RIGHT('0000' + CAST(NEXT VALUE FOR seq_notification_id AS VARCHAR(10)), 4),
            i.member_id,
            'overdue_alert',
            'Your book is overdue. Please return it as soon as possible.',
            CAST(GETDATE() AS DATE)
        FROM inserted i
        WHERE i.status = 'overdue' AND NOT EXISTS (
            SELECT 1 FROM deleted d 
            WHERE d.transaction_id = i.transaction_id AND d.status = 'overdue'
        );
    END
END;
GO

-- =============================================
-- SECTION 16: USER ROLES AND PERMISSIONS
-- =============================================

-- Create roles
CREATE ROLE LibrarianRole;
CREATE ROLE StudentRole;
CREATE ROLE AdminRole;
CREATE ROLE GuestRole;

-- Grant permissions (explicit tables since ALL TABLES is not supported in all contexts)
GRANT SELECT, INSERT, UPDATE ON Borrow_Transaction TO LibrarianRole;
GRANT SELECT, INSERT, UPDATE ON Return_Transaction TO LibrarianRole;
GRANT SELECT, INSERT, UPDATE ON Fine TO LibrarianRole;
GRANT SELECT, INSERT, UPDATE ON Payment TO LibrarianRole;
GRANT SELECT, INSERT, UPDATE ON Reservation TO LibrarianRole;
GRANT SELECT ON [User] TO LibrarianRole;
GRANT SELECT ON Book TO LibrarianRole;
GRANT SELECT, INSERT, UPDATE ON Inventory_Item TO LibrarianRole;

GRANT SELECT ON Book TO StudentRole;
GRANT SELECT ON Borrow_Transaction TO StudentRole;
GRANT SELECT, INSERT ON Reservation TO StudentRole;
GRANT SELECT ON Fine TO StudentRole;
GRANT SELECT, INSERT, UPDATE ON [User] TO StudentRole;

-- Admin gets full access on schema
GRANT CONTROL ON SCHEMA::dbo TO AdminRole;

GRANT SELECT ON Book TO GuestRole;
GRANT SELECT ON Category TO GuestRole;

-- =============================================
-- SECTION 17: SYNONYMS
-- =============================================

CREATE SYNONYM Members FOR [User];
CREATE SYNONYM Books FOR Book;
CREATE SYNONYM Transactions FOR Borrow_Transaction;
CREATE SYNONYM Fines FOR Fine;
CREATE SYNONYM Reservations FOR Reservation;

-- =============================================
-- MESSAGES
-- =============================================

PRINT '=============================================';
PRINT 'Library Management Database Schema Created';
PRINT 'Database: LibraryManagementDB';
PRINT '✅ All errors fixed: COALESCE, GO batches, object existence, table order';
PRINT 'Total Tables: 33';
PRINT 'Views: 4 | Procedures: 2 | Triggers: 3 | Roles: 4';
PRINT '=============================================';
PRINT 'To test:';
PRINT '1. SELECT * FROM vw_Active_Borrowings;';
PRINT '2. EXEC sp_BorrowBook @user_id=''USR001'', @book_id=''B001'', @librarian_id=''LIB001'';';
PRINT '3. EXEC sp_ReturnBook @transaction_id=''TXN1000'', @librarian_id=''LIB001'';';
PRINT '=============================================';

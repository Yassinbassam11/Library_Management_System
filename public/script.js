const API_URL = 'http://localhost:3000/api';

document.addEventListener('DOMContentLoaded', () => {
    // Navigation Logic
    const navLinks = document.querySelectorAll('nav ul li a');
    navLinks.forEach(link => {
        link.addEventListener('click', (e) => {
            e.preventDefault();
            const target = e.target.getAttribute('href').substring(1);

            navLinks.forEach(l => l.classList.remove('active'));
            e.target.classList.add('active');

            document.querySelectorAll('.page').forEach(p => p.classList.remove('active'));
            document.getElementById(target).classList.add('active');

            // Refresh data when switching tabs
            if (target === 'dashboard') loadDashboard();
            if (target === 'books') fetchBooks();
            if (target === 'members') fetchMembers();
            if (target === 'borrowings') fetchAllBorrowings('active');
            if (target === 'circulation') loadCirculationDropdowns();
        });
    });

    // Initial Load
    loadDashboard();
    fetchBooks();
    fetchMembers();
    loadCirculationDropdowns(); // Populate dropdowns immediately

    // Event Listeners
    document.getElementById('add-book-form').addEventListener('submit', handleAddBook);
    document.getElementById('add-member-form').addEventListener('submit', handleAddMember);
    document.getElementById('borrow-form').addEventListener('submit', handleBorrow);
    document.getElementById('return-form').addEventListener('submit', handleReturn);
});

// --- DASHBOARD ---
async function loadDashboard() {
    try {
        const statsRes = await fetch(`${API_URL}/borrowings/active`);
        const activeLoans = await statsRes.json();
        const overdueRes = await fetch(`${API_URL}/borrowings/overdue`);
        const overdueItems = await overdueRes.json();

        // Need stats endpoint if we want total counts, but we can approximate or add stats endpoint later
        // For now, let's just show counts from these views
        document.getElementById('stat-active').innerText = activeLoans.length;
        document.getElementById('stat-overdue').innerText = overdueItems.length;

        // Populate Active Loans Table
        const tbody = document.querySelector('#active-loans-table tbody');
        tbody.innerHTML = '';
        activeLoans.slice(0, 5).forEach(loan => {
            tbody.innerHTML += `
                <tr>
                    <td>${loan.transaction_id}</td>
                    <td>${loan.user_name}</td>
                    <td>${loan.book_title}</td>
                    <td>${new Date(loan.due_date).toLocaleDateString()}</td>
                    <td>${loan.days_remaining} days</td>
                    <td>
                        <button class="action-btn edit-btn" onclick="quickReturn('${loan.transaction_id}')"><i class="fas fa-undo"></i> Return</button>
                    </td>
                </tr>
            `;
        });

    } catch (err) { console.error('Dashboard Error:', err); }
}

// --- BOOKS ---
async function fetchBooks(search = '') {
    try {
        const res = await fetch(`${API_URL}/books?search=${search}`);
        const books = await res.json();
        const tbody = document.querySelector('#books-table tbody');
        tbody.innerHTML = '';

        books.forEach(b => {
            tbody.innerHTML += `
                <tr>
                    <td>${b.book_id}</td>
                    <td>${b.isbn}</td>
                    <td>${b.title}</td>
                    <td>${b.publication_year}</td>
                    <td>${b.location_shelf || '-'}</td>
                    <td>
                        <button class="action-btn edit-btn" onclick="editBook('${b.book_id}', '${b.isbn}', \`${b.title}\`, ${b.publication_year}, '${b.language || ''}', ${b.number_of_pages || 0}, '${b.location_shelf || ''}')"><i class="fas fa-edit"></i> Edit</button>
                        <button class="action-btn delete-btn" onclick="deleteBook('${b.book_id}')"><i class="fas fa-trash"></i> Delete</button>
                    </td>
                </tr>
            `;
        });

        // Update stats just in case
        document.getElementById('stat-books').innerText = books.length;
    } catch (err) { console.error(err); }
}

async function handleAddBook(e) {
    e.preventDefault();
    const form = e.target;
    const isEditMode = form.dataset.editMode === 'true';
    const bookId = document.getElementById('new-book-id').value;

    const body = {
        book_id: bookId,
        isbn: document.getElementById('new-book-isbn').value,
        title: document.getElementById('new-book-title').value,
        publication_year: parseInt(document.getElementById('new-book-year').value),
        number_of_pages: parseInt(document.getElementById('new-book-pages').value) || 0,
        location_shelf: document.getElementById('new-book-shelf').value,
        cost: 0,
        language: 'English'
    };

    try {
        const url = isEditMode ? `${API_URL}/books/${bookId}` : `${API_URL}/books`;
        const method = isEditMode ? 'PUT' : 'POST';

        const res = await fetch(url, {
            method: method,
            headers: { 'Content-Type': 'application/json' },
            body: JSON.stringify(body)
        });
        const data = await res.json();
        if (data.error) alert('Error: ' + data.error);
        else {
            alert(isEditMode ? 'Book Updated!' : 'Book Added!');
            hideModal('add-book-modal');
            fetchBooks();
            // Reset form and edit mode
            form.reset();
            form.dataset.editMode = 'false';
            document.getElementById('new-book-id').readOnly = false;
            document.querySelector('#add-book-modal h2').innerText = 'Add New Book';
        }
    } catch (err) { console.error(err); }
}

// --- MEMBERS ---
async function fetchMembers() {
    try {
        const res = await fetch(`${API_URL}/users`);
        const members = await res.json();
        const tbody = document.querySelector('#members-table tbody');
        tbody.innerHTML = '';

        members.forEach(m => {
            tbody.innerHTML += `
                <tr>
                    <td>${m.user_id}</td>
                    <td>${m.first_name} ${m.last_name}</td>
                    <td>${m.email}</td>
                    <td><span class="status ${m.status}">${m.status}</span></td>
                    <td>${m.current_borrowed_count}</td>
                    <td>
                        <button class="action-btn edit-btn" onclick="editMember('${m.user_id}', '${m.first_name}', '${m.last_name}', '${m.email}', '${m.status}')"><i class="fas fa-edit"></i> Edit</button>
                        <button class="action-btn delete-btn" onclick="deleteMember('${m.user_id}')"><i class="fas fa-trash"></i> Delete</button>
                    </td>
                </tr>
            `;
        });

        document.getElementById('stat-members').innerText = members.length;
    } catch (err) { console.error(err); }
}

async function handleAddMember(e) {
    e.preventDefault();
    const form = e.target;
    const isEditMode = form.dataset.editMode === 'true';
    const userId = document.getElementById('new-member-id').value;

    const body = {
        user_id: userId,
        first_name: document.getElementById('new-member-first').value,
        last_name: document.getElementById('new-member-last').value,
        email: document.getElementById('new-member-email').value,
        membership_expiry_date: document.getElementById('new-member-expiry').value,
        status: 'active'
    };

    try {
        const url = isEditMode ? `${API_URL}/users/${userId}` : `${API_URL}/users`;
        const method = isEditMode ? 'PUT' : 'POST';

        const res = await fetch(url, {
            method: method,
            headers: { 'Content-Type': 'application/json' },
            body: JSON.stringify(body)
        });
        const data = await res.json();
        if (data.error) alert('Error: ' + data.error);
        else {
            alert(isEditMode ? 'Member Updated!' : 'Member Added!');
            hideModal('add-member-modal');
            fetchMembers();
            // Reset form and edit mode
            form.reset();
            form.dataset.editMode = 'false';
            document.getElementById('new-member-id').readOnly = false;
            document.querySelector('#add-member-modal h2').innerText = 'Add New Member';
        }
    } catch (err) { console.error(err); }
}

// --- CIRCULATION ---
async function handleBorrow(e) {
    e.preventDefault();
    const body = {
        user_id: document.getElementById('borrow-user-id').value,
        book_id: document.getElementById('borrow-book-id').value,
        librarian_id: document.getElementById('borrow-lib-id').value
    };

    try {
        const res = await fetch(`${API_URL}/borrow`, {
            method: 'POST',
            headers: { 'Content-Type': 'application/json' },
            body: JSON.stringify(body)
        });
        const data = await res.json();
        if (data.error) alert('Error: ' + data.error);
        else {
            alert(`Success! Transaction ID: ${data.details.transaction_id}\nDue Date: ${new Date(data.details.due_date).toLocaleDateString()}`);
            document.getElementById('borrow-form').reset();
            loadDashboard(); // Update stats
            loadCirculationDropdowns(); // Update dropdowns
        }
    } catch (err) { console.error(err); }
}

async function handleReturn(e) {
    e.preventDefault();
    const body = {
        transaction_id: document.getElementById('return-txn-id').value,
        librarian_id: document.getElementById('return-lib-id').value,
        is_damaged: document.getElementById('return-damaged').checked
    };

    try {
        const res = await fetch(`${API_URL}/return`, {
            method: 'POST',
            headers: { 'Content-Type': 'application/json' },
            body: JSON.stringify(body)
        });
        const data = await res.json();
        if (data.error) alert('Error: ' + data.error);
        else {
            alert(data.message + (data.details.fine_assessed > 0 ? `\nFine Assessed: $${data.details.fine_assessed}` : ''));
            document.getElementById('return-form').reset();
            loadDashboard();
            loadCirculationDropdowns();
        }
    } catch (err) { console.error(err); }
}

// --- UTILS ---
function showModal(id) {
    document.getElementById(id).style.display = 'flex';

    // Auto-fill IDs if adding new records (not editing)
    const bookForm = document.getElementById('add-book-form');
    const memberForm = document.getElementById('add-member-form');

    if (id === 'add-book-modal' && bookForm.dataset.editMode !== 'true') {
        autoFillBookId();
    } else if (id === 'add-member-modal' && memberForm.dataset.editMode !== 'true') {
        autoFillMemberId();
    }
}

function hideModal(id) {
    document.getElementById(id).style.display = 'none';
}

// --- BORROWINGS ---
async function fetchAllBorrowings(filter = 'active') {
    try {
        const res = await fetch(`${API_URL}/borrowings?filter=${filter}`);
        const borrowings = await res.json();
        const tbody = document.querySelector('#all-borrowings-table tbody');
        tbody.innerHTML = '';

        borrowings.forEach(b => {
            const borrowDate = new Date(b.borrow_date).toLocaleDateString();
            const dueDate = new Date(b.due_date).toLocaleDateString();
            const returnDate = b.return_date ? new Date(b.return_date).toLocaleDateString() : '-';

            tbody.innerHTML += `
                <tr>
                    <td>${b.transaction_id}</td>
                    <td>${b.user_name}</td>
                    <td>${b.book_title}</td>
                    <td>${borrowDate}</td>
                    <td>${dueDate}</td>
                    <td>${returnDate}</td>
                    <td><span class="status ${b.status}">${b.status}</span></td>
                    <td>
                        ${b.status !== 'returned' ? `<button class="action-btn edit-btn" onclick="quickReturn('${b.transaction_id}')"><i class="fas fa-undo"></i> Return</button>` : ''}
                    </td>
                </tr>
            `;
        });
    } catch (err) { console.error(err); }
}

// --- CIRCULATION DROPDOWNS ---
async function loadCirculationDropdowns() {
    try {
        // Load users
        const usersRes = await fetch(`${API_URL}/users`);
        const users = await usersRes.json();
        const userSelect = document.getElementById('borrow-user-id');
        userSelect.innerHTML = '<option value="">Select a user...</option>';
        users.filter(u => u.status === 'active').forEach(u => {
            userSelect.innerHTML += `<option value="${u.user_id}">${u.user_id} - ${u.first_name} ${u.last_name}</option>`;
        });

        // Load books
        const booksRes = await fetch(`${API_URL}/books`);
        const books = await booksRes.json();
        const bookSelect = document.getElementById('borrow-book-id');
        bookSelect.innerHTML = '<option value="">Select a book...</option>';
        books.forEach(b => {
            bookSelect.innerHTML += `<option value="${b.book_id}">${b.book_id} - ${b.title}</option>`;
        });

        // Load Active Loans for Return Dropdown
        const activeRes = await fetch(`${API_URL}/borrowings/active`);
        const activeLoans = await activeRes.json();
        const returnSelect = document.getElementById('return-txn-id');
        const currentVal = returnSelect.value;
        returnSelect.innerHTML = '<option value="">Select a loan to return...</option>';
        activeLoans.forEach(l => {
            returnSelect.innerHTML += `<option value="${l.transaction_id}">${l.transaction_id} - ${l.book_title} (${l.user_name})</option>`;
        });
        if (currentVal) returnSelect.value = currentVal;

        // Load Librarians
        const libRes = await fetch(`${API_URL}/librarians`);
        const libs = await libRes.json();
        document.querySelectorAll('.librarian-select').forEach(select => {
            const val = select.value;
            select.innerHTML = '<option value="">Select a librarian...</option>';
            libs.forEach(lib => {
                select.innerHTML += `<option value="${lib.librarian_id}">${lib.first_name} ${lib.last_name}</option>`;
            });
            if (val) select.value = val;
            else if (libs.length > 0) select.value = libs[0].librarian_id; // Default to first
        });

    } catch (err) { console.error(err); }
}

// --- AUTO-FILL ID HELPERS ---
async function autoFillMemberId() {
    try {
        const res = await fetch(`${API_URL}/users`);
        const members = await res.json();
        const input = document.getElementById('new-member-id');

        // Extract numbers from "USRXXX" and find max
        let maxNum = 0;
        members.forEach(m => {
            const num = parseInt(m.user_id.replace('USR', ''));
            if (!isNaN(num) && num > maxNum) maxNum = num;
        });

        const nextId = `USR${(maxNum + 1).toString().padStart(3, '0')}`;
        input.value = nextId;
    } catch (err) { console.error('Auto-fill Member ID Error:', err); }
}

async function autoFillBookId() {
    try {
        const res = await fetch(`${API_URL}/books`);
        const books = await res.json();
        const input = document.getElementById('new-book-id');

        // Extract numbers from "BXXX" and find max
        let maxNum = 0;
        books.forEach(b => {
            const num = parseInt(b.book_id.replace('B', ''));
            if (!isNaN(num) && num > maxNum) maxNum = num;
        });

        const nextId = `B${(maxNum + 1).toString().padStart(3, '0')}`;
        input.value = nextId;
    } catch (err) { console.error('Auto-fill Book ID Error:', err); }
}

function quickReturn(txnId) {
    // Switch to circulation tab
    document.querySelector('a[href="#circulation"]').click();

    // Select the transaction in the dropdown
    setTimeout(() => {
        const select = document.getElementById('return-txn-id');
        select.value = txnId;
    }, 100);
}

// --- EDIT/DELETE HANDLERS ---

// Books
function editBook(id, isbn, title, year, lang, pages, shelf) {
    // Populate the modal with existing data
    document.getElementById('new-book-id').value = id;
    document.getElementById('new-book-id').readOnly = true; // Can't change ID
    document.getElementById('new-book-isbn').value = isbn;
    document.getElementById('new-book-title').value = title;
    document.getElementById('new-book-year').value = year;
    document.getElementById('new-book-pages').value = pages;
    document.getElementById('new-book-shelf').value = shelf;

    // Change modal title
    document.querySelector('#add-book-modal h2').innerText = 'Edit Book';

    // Mark as edit mode
    document.getElementById('add-book-form').dataset.editMode = 'true';

    showModal('add-book-modal');
}

async function deleteBook(id) {
    if (!confirm('Delete this book?')) return;
    try {
        const res = await fetch(`${API_URL}/books/${id}`, { method: 'DELETE' });
        const data = await res.json();
        if (data.error) alert('Error: ' + data.error);
        else {
            alert('Book deleted!');
            fetchBooks();
        }
    } catch (err) { console.error(err); }
}

// Members
function editMember(id, firstName, lastName, email, status) {
    // Populate the modal with existing data
    document.getElementById('new-member-id').value = id;
    document.getElementById('new-member-id').readOnly = true;
    document.getElementById('new-member-first').value = firstName;
    document.getElementById('new-member-last').value = lastName;
    document.getElementById('new-member-email').value = email;

    // Change modal title
    document.querySelector('#add-member-modal h2').innerText = 'Edit Member';

    // Mark as edit mode
    document.getElementById('add-member-form').dataset.editMode = 'true';

    showModal('add-member-modal');
}

async function deleteMember(id) {
    if (!confirm('Delete this member?')) return;
    try {
        const res = await fetch(`${API_URL}/users/${id}`, { method: 'DELETE' });
        const data = await res.json();
        if (data.error) alert('Error: ' + data.error);
        else {
            alert('Member deleted!');
            fetchMembers();
        }
    } catch (err) { console.error(err); }
}


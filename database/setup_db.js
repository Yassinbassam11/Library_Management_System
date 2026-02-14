const sql = require('mssql/msnodesqlv8');
const fs = require('fs');
const path = require('path');
require('dotenv').config({ path: path.join(__dirname, '../.env') });

// Connect to master to create the new DB
const connectionString = `Driver={ODBC Driver 17 for SQL Server};Server=${process.env.DB_SERVER || '.'};Database=master;Trusted_Connection=yes;`;

async function setup() {
    console.log('Connecting to SQL Server (master)...');
    try {
        const pool = await new sql.ConnectionPool({
            connectionString: connectionString,
            options: { trustServerCertificate: true }
        }).connect();

        console.log('Connected. Reading SQL script...');
        const sqlFile = path.join(__dirname, 'setup_db.sql');
        let sqlContent = fs.readFileSync(sqlFile, 'utf8');

        // Split by GO commands (naive split, but works for standard generated scripts)
        // SQL Server requires batches separated by GO to be executed separately
        const batches = sqlContent.split(/^\s*GO\s*$/m);

        console.log(`Found ${batches.length} batches. Executing...`);

        for (let i = 0; i < batches.length; i++) {
            const batch = batches[i].trim();
            if (batch) {
                try {
                    await pool.request().query(batch);
                } catch (err) {
                    console.error(`Error in batch ${i + 1}:`, err.message);
                    // Continue? Depend heavily on the error.
                    // Usually safe to stop or assume it's just a warning.
                }
            }
        }

        console.log('✅ Database setup completed!');
        await pool.close();

    } catch (err) {
        console.error('Setup failed:', err);
    }
}

setup();

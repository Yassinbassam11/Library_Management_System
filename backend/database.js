const sql = require('mssql/msnodesqlv8');
const path = require('path');
require('dotenv').config({ path: path.join(__dirname, '../.env') });

const connectionString = `Driver={ODBC Driver 17 for SQL Server};Server=${process.env.DB_SERVER || '.'};Database=${process.env.DB_NAME};Trusted_Connection=yes;`;

const pool = new sql.ConnectionPool({
    connectionString: connectionString,
    options: {
        trustServerCertificate: true,
        enableArithAbort: true
    }
});

const poolConnect = pool.connect();

poolConnect.then(() => {
    console.log(`✅ Connected to SQL Server: ${process.env.DB_NAME}`);
}).catch(err => {
    console.error('❌ Database connection failed:', err);
});

module.exports = {
    sql,
    pool,
    poolConnect
};

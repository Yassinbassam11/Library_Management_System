const sql = require('mssql/msnodesqlv8');

const server = process.env.DB_SERVER || '.';
const db = 'master'; // Connect to master just to test connection

async function testConnection(driverName) {
    console.log(`\nTesting with Driver: ${driverName}...`);
    try {
        const pool = new sql.ConnectionPool({
            driver: 'msnodesqlv8',
            connectionString: `Driver=${driverName};Server=${server};Database=${db};Trusted_Connection=yes;`
        });
        await pool.connect();
        console.log(`✅ SUCCESS! Connected using ${driverName}`);
        await pool.close();
        return true;
    } catch (err) {
        console.log(`❌ FAILED with ${driverName}`);
        console.log(`   Error: ${err.message}`);
        return false;
    }
}

async function run() {
    const drivers = [
        '{ODBC Driver 17 for SQL Server}',
        '{ODBC Driver 18 for SQL Server}',
        '{SQL Server Native Client 11.0}',
        '{SQL Server}'
    ];

    console.log(`Target Server: ${server}`);

    for (const driver of drivers) {
        const success = await testConnection(driver);
        if (success) {
            console.log(`\nRECOMMENDATION: Update your configuration to use Driver=${driver}`);
            process.exit(0);
        }
    }

    console.log('\nALL ATTEMPTS FAILED. Please double check your Server Name.');
}

run();

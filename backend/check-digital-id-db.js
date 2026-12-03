require("dotenv").config();
const sequelize = require("./src/config/database");

(async () => {
    try {
        const [rows] = await sequelize.query(`
            SELECT e.enumlabel AS status
            FROM pg_type t
            JOIN pg_enum e ON t.oid = e.enumtypid
            WHERE t.typname = 'enum_digital_ids_status'
            ORDER BY e.enumsortorder
        `);
        console.table(rows);
    } catch (error) {
        console.error(error.message);
    } finally {
        await sequelize.close();
    }
})();

require("dotenv").config();
const sequelize = require("./src/config/database");

(async () => {
    try {
        await sequelize.query(
            "ALTER TYPE enum_digital_ids_status ADD VALUE IF NOT EXISTS 'REVOKED'"
        );
        console.log("REVOKED status added successfully");
    } catch (error) {
        console.error(error.message);
    } finally {
        await sequelize.close();
    }
})();

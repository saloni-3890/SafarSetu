
"use strict";

module.exports = {
    async up(queryInterface) {
        await queryInterface.sequelize.query(`
            CREATE TABLE IF NOT EXISTS rides (
                id SERIAL PRIMARY KEY,
                "userId" INTEGER NOT NULL
                    REFERENCES users(id) ON DELETE CASCADE,
                destination VARCHAR(255) NOT NULL,
                "driverName" VARCHAR(100) NOT NULL,
                "vehicleNumber" VARCHAR(30) NOT NULL,
                "expectedArrival" TIMESTAMP WITH TIME ZONE,
                "startTime" TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT NOW(),
                "endTime" TIMESTAMP WITH TIME ZONE,
                latitude DOUBLE PRECISION,
                longitude DOUBLE PRECISION,
                "lastLocationAt" TIMESTAMP WITH TIME ZONE,
                status VARCHAR(20) NOT NULL DEFAULT 'ACTIVE',
                "createdAt" TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT NOW(),
                "updatedAt" TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT NOW()
            );

            CREATE INDEX IF NOT EXISTS rides_user_id_idx
            ON rides("userId");

            CREATE INDEX IF NOT EXISTS rides_status_idx
            ON rides(status);

            CREATE UNIQUE INDEX IF NOT EXISTS one_active_ride_per_user
            ON rides("userId")
            WHERE status = 'ACTIVE';
        `);
    },

    async down(queryInterface) {
        await queryInterface.sequelize.query(`
            DROP TABLE IF EXISTS rides;
        `);
    }
};

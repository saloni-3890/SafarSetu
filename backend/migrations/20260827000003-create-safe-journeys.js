"use strict";

module.exports = {
    async up(queryInterface, Sequelize) {
        await queryInterface.createTable("safe_journeys", {
            id: {
                type: Sequelize.INTEGER,
                autoIncrement: true,
                primaryKey: true,
                allowNull: false,
            },
            userId: {
                type: Sequelize.INTEGER,
                allowNull: false,
                references: {
                    model: "users",
                    key: "id",
                },
                onUpdate: "CASCADE",
                onDelete: "CASCADE",
            },
            destination: {
                type: Sequelize.STRING,
                allowNull: false,
            },
            startTime: {
                type: Sequelize.DATE,
                allowNull: false,
                defaultValue: Sequelize.NOW,
            },
            expectedArrival: {
                type: Sequelize.DATE,
                allowNull: false,
            },
            lastCheckIn: {
                type: Sequelize.DATE,
                allowNull: true,
            },
            status: {
                type: Sequelize.ENUM(
                    "ACTIVE",
                    "COMPLETED",
                    "CANCELLED",
                    "MISSED"
                ),
                allowNull: false,
                defaultValue: "ACTIVE",
            },
            createdAt: {
                type: Sequelize.DATE,
                allowNull: false,
            },
            updatedAt: {
                type: Sequelize.DATE,
                allowNull: false,
            },
        });
    },

    async down(queryInterface) {
        await queryInterface.dropTable("safe_journeys");
    },
};
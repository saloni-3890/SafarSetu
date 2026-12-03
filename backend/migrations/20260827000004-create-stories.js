"use strict";

module.exports = {
    async up(queryInterface, Sequelize) {
        await queryInterface.createTable("stories", {
            id: {
                type: Sequelize.INTEGER,
                autoIncrement: true,
                primaryKey: true,
                allowNull: false,
            },
            userId: {
                type: Sequelize.INTEGER,
                allowNull: true,
                references: {
                    model: "users",
                    key: "id",
                },
                onUpdate: "CASCADE",
                onDelete: "SET NULL",
            },
            title: {
                type: Sequelize.STRING,
                allowNull: false,
            },
            content: {
                type: Sequelize.TEXT,
                allowNull: false,
            },
            category: {
                type: Sequelize.ENUM(
                    "SAFETY",
                    "HARASSMENT",
                    "TRAVEL",
                    "COLLEGE",
                    "WORKPLACE",
                    "ONLINE_SAFETY",
                    "OTHER"
                ),
                allowNull: false,
                defaultValue: "OTHER",
            },
            isAnonymous: {
                type: Sequelize.BOOLEAN,
                allowNull: false,
                defaultValue: true,
            },
            status: {
                type: Sequelize.ENUM(
                    "PENDING",
                    "APPROVED",
                    "REJECTED"
                ),
                allowNull: false,
                defaultValue: "PENDING",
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
        await queryInterface.dropTable("stories");
    },
};
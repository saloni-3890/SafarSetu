'use strict';

/** @type {import('sequelize-cli').Migration} */
module.exports = {
    async up(queryInterface, Sequelize) {
        const table = await queryInterface.describeTable('users');

        if (!table.role) {
            await queryInterface.addColumn('users', 'role', {
                type: Sequelize.ENUM('USER', 'ADMIN'),
                allowNull: false,
                defaultValue: 'USER',
            });
        }
    },

    async down(queryInterface) {
        const table = await queryInterface.describeTable('users');

        if (table.role) {
            await queryInterface.removeColumn('users', 'role');
        }
    },
};
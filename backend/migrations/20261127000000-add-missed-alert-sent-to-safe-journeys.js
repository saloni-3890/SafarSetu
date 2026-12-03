
"use strict";

module.exports = {
  async up(queryInterface, Sequelize) {
    const table = await queryInterface.describeTable("safe_journeys");

    if (!table.missedAlertSent) {
      await queryInterface.addColumn("safe_journeys", "missedAlertSent", {
        type: Sequelize.BOOLEAN,
        allowNull: false,
        defaultValue: false,
      });
    }
  },

  async down(queryInterface) {
    const table = await queryInterface.describeTable("safe_journeys");

    if (table.missedAlertSent) {
      await queryInterface.removeColumn(
        "safe_journeys",
        "missedAlertSent"
      );
    }
  },
};

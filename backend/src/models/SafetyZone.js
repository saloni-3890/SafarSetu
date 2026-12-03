
const { DataTypes } = require("sequelize");
const sequelize = require("../config/database");

const SafetyZone = sequelize.define("SafetyZone", {
    id: { type: DataTypes.INTEGER, autoIncrement: true, primaryKey: true },
    name: { type: DataTypes.STRING(150), allowNull: false },
    type: {
        type: DataTypes.ENUM("SAFE", "RESTRICTED", "HIGH_RISK"),
        allowNull: false
    },
    latitude: { type: DataTypes.DOUBLE, allowNull: false },
    longitude: { type: DataTypes.DOUBLE, allowNull: false },
    radius: { type: DataTypes.DOUBLE, allowNull: false, defaultValue: 300 },
    description: { type: DataTypes.TEXT, allowNull: true },
    isActive: { type: DataTypes.BOOLEAN, defaultValue: true }
}, {
    tableName: "safety_zones",
    timestamps: true
});

module.exports = SafetyZone;

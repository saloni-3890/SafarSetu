
const { DataTypes } = require("sequelize");
const sequelize = require("../config/database");

const TouristLocation = sequelize.define("TouristLocation", {
    id: { type: DataTypes.INTEGER, autoIncrement: true, primaryKey: true },
    userId: { type: DataTypes.INTEGER, allowNull: false },
    latitude: { type: DataTypes.DOUBLE, allowNull: false },
    longitude: { type: DataTypes.DOUBLE, allowNull: false },
    accuracy: { type: DataTypes.DOUBLE, allowNull: true },
    recordedAt: { type: DataTypes.DATE, defaultValue: DataTypes.NOW }
}, {
    tableName: "tourist_locations",
    timestamps: true
});

module.exports = TouristLocation;

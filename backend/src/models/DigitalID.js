
const { DataTypes } = require("sequelize");
const sequelize = require("../config/database");

const DigitalID = sequelize.define("DigitalID", {
    id: { type: DataTypes.INTEGER, autoIncrement: true, primaryKey: true },
    userId: { type: DataTypes.INTEGER, allowNull: false, unique: true },
    idNumber: { type: DataTypes.STRING(100), allowNull: false, unique: true },
    verificationHash: { type: DataTypes.STRING(255), allowNull: false },
   status: {
    type: DataTypes.ENUM("PENDING", "VERIFIED", "REJECTED", "REVOKED"),
    defaultValue: "PENDING",
    allowNull: false
},
    issuer: { type: DataTypes.STRING(150), allowNull: true },
    verifiedAt: { type: DataTypes.DATE, allowNull: true }
}, {
    tableName: "digital_ids",
    timestamps: true
});

module.exports = DigitalID;

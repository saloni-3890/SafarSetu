
const { DataTypes } = require("sequelize");
const sequelize = require("../config/database");

const Evidence = sequelize.define(
    "Evidence",
    {
        id: {
            type: DataTypes.INTEGER,
            autoIncrement: true,
            primaryKey: true,
        },

        userId: {
            type: DataTypes.INTEGER,
            allowNull: false,
        },

        originalName: {
            type: DataTypes.STRING(255),
            allowNull: false,
        },

        fileName: {
            type: DataTypes.STRING(255),
            allowNull: false,
            unique: true,
        },

        fileType: {
            type: DataTypes.ENUM("PHOTO", "VIDEO", "AUDIO", "DOCUMENT"),
            allowNull: false,
        },

        mimeType: {
            type: DataTypes.STRING(100),
            allowNull: false,
        },

        fileSize: {
            type: DataTypes.BIGINT,
            allowNull: false,
        },
    },
    {
        tableName: "evidences",
        timestamps: true,
    }
);

module.exports = Evidence;

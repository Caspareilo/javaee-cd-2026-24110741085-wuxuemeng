package com.example.tax.support;

import com.example.tax.util.Db;

import java.sql.Connection;

/** Small externally orchestrated probe for db.properties/environment precedence. */
public final class DbConfigurationProbe {

    private DbConfigurationProbe() {
    }

    public static void main(String[] args) {
        copyProbeProperty("PROBE_SYSTEM_URL", "tax.db.url");
        copyProbeProperty("PROBE_SYSTEM_USERNAME", "tax.db.username");
        copyProbeProperty("PROBE_SYSTEM_PASSWORD", "tax.db.password");
        copyProbeProperty("PROBE_SYSTEM_DRIVER", "tax.db.driver");
        try (Connection connection = Db.getConnection()) {
            if (!connection.isValid(2)) {
                System.exit(2);
            }
            System.out.println("CONFIG_OK");
        } catch (Exception e) {
            // Never print connection properties or credentials.
            System.err.println("CONFIG_FAILED");
            System.exit(2);
        } finally {
            Db.resetForTests();
        }
    }

    private static void copyProbeProperty(String environmentName, String systemName) {
        String value = System.getenv(environmentName);
        if (value != null) {
            System.setProperty(systemName, value);
        }
    }
}

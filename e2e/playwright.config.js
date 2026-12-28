const { defineConfig } = require("@playwright/test");

const browsers = ["chromium", "firefox", "webkit"];
const viewports = [
  { name: "390x844", width: 390, height: 844 },
  { name: "768x900", width: 768, height: 900 },
  { name: "1440x900", width: 1440, height: 900 }
];

module.exports = defineConfig({
  testDir: "./tests",
  timeout: 240000,
  expect: { timeout: 10000 },
  fullyParallel: false,
  workers: 3,
  retries: 0,
  reporter: [["list"]],
  use: {
    baseURL: process.env.E2E_BASE_URL || "http://127.0.0.1:18083",
    headless: true,
    trace: "retain-on-failure",
    screenshot: "only-on-failure",
    video: "off"
  },
  projects: browsers.flatMap((browser) =>
    viewports.map((viewport) => ({
      name: `${browser}-${viewport.name}`,
      use: {
        browserName: browser,
        viewport: { width: viewport.width, height: viewport.height }
      }
    }))
  )
});

const { test, expect } = require("@playwright/test");

const DEMO = {
  admin: ["admin", "Admin@123"],
  clerk: ["clerk1", "Clerk@123"],
  reviewer: ["reviewer1", "Reviewer@123"],
  analyst: ["analyst1", "Analyst@123"]
};

async function login(page, credentials) {
  await page.goto("/auth/login.action");
  await page.locator("#username").fill(credentials[0]);
  await page.locator("#password").fill(credentials[1]);
  await page.locator("#loginSubmit").click();
  await expect(page).toHaveURL(/dashboard\.action/);
}

async function logout(page) {
  const form = page.locator('form[action$="/auth/logout.action"]');
  if (await form.count()) {
    await form.locator("button").click();
    await expect(page).toHaveURL(/auth\/login\.action/);
  } else {
    await page.goto("/auth/logout.action");
  }
}

async function assertNoHorizontalOverflow(page, label) {
  const dimensions = await page.evaluate(() => ({
    viewport: window.innerWidth,
    document: document.documentElement.scrollWidth,
    body: document.body.scrollWidth
  }));
  expect(
    Math.max(dimensions.document, dimensions.body),
    `${label} should not cause horizontal overflow`
  ).toBeLessThanOrEqual(dimensions.viewport + 1);
}

async function acceptDialogs(page) {
  page.on("dialog", async (dialog) => dialog.accept());
}

async function fillVat(page, amount, remarkValue = "E2E workflow") {
  await page.locator("#field_sales_amount").fill(String(amount));
  await page.locator("#field_deductible_amount").fill("100.00");
  await page.locator('[name="field_tax_method"][value="一般计税"]').check();
  await page.locator('[name="field_declaration_cycle"][value="月度"]').check();
  await page.locator("#field_has_contract").check();
  await page.locator("#field_remark").fill(remarkValue);
}

async function saveDeclaration(page, taxpayerId, start, end, mode = "submit") {
  await page.goto("/declarations/create.action?typeId=1");
  await page.locator("#taxpayerId").selectOption(String(taxpayerId));
  await page.locator("#periodStart").fill(start);
  await page.locator("#periodEnd").fill(end);
  await fillVat(page, "1234.56");
  await page.locator(`button[name="action"][value="${mode}"]`).click();
  await expect(page).toHaveURL(/declarations\/detail\.action\?id=/);
  return Number(new URL(page.url()).searchParams.get("id"));
}

async function expectErrorSummary(page, fieldId) {
  const summary = page.locator("#error-summary");
  await expect(summary).toBeVisible();
  await expect(summary).toBeFocused();
  await page.locator(`[data-error-link="target:${fieldId}"]`).click();
  await expect(page.locator(`#${fieldId}`)).toBeFocused();
}

test("cross-browser business, viewport and accessible-error matrix", async ({ page, context, browserName }, testInfo) => {
  const projectKey = testInfo.project.name.replace(/[^a-z0-9]/gi, "").toLowerCase();
  const taxpayerCode = `E2E-${projectKey}`.slice(0, 40);
  const taxpayerName = `E2E ${projectKey} <img src=x onerror="window.__xss=1">`;
  const registerPassword = `Pass1234${projectKey.slice(-4)}`;
  const registerUser = `e2e_${projectKey}`.slice(0, 50);
  let taxpayerId;

  await acceptDialogs(page);
  await login(page, DEMO.admin);
  await assertNoHorizontalOverflow(page, "dashboard");

  await page.goto("/taxpayers/create.action");
  await page.locator("#taxpayerCode").fill(taxpayerCode);
  await page.locator("#taxpayerName").fill(taxpayerName);
  await page.locator('form[action$="/taxpayers/save.action"] button[type="submit"]').click();
  await expect(page).toHaveURL(/taxpayers\.action/);
  await expect(page.locator("body")).toContainText(taxpayerCode);
  expect(await page.evaluate(() => window.__xss)).toBeUndefined();
  await expect(page.locator("img[src='x']")).toHaveCount(0);
  const detailHref = await page.locator("tr", { hasText: taxpayerCode })
    .locator('a[href*="taxpayers/detail.action"]').first().getAttribute("href");
  taxpayerId = Number(new URL(detailHref, page.url()).searchParams.get("id"));
  expect(taxpayerId).toBeGreaterThan(0);
  await assertNoHorizontalOverflow(page, "taxpayer list");
  await logout(page);

  const registrationContext = await context.browser().newContext({
    viewport: page.viewportSize()
  });
  const registrationPage = await registrationContext.newPage();
  await registrationPage.goto("/auth/login.action");
  await registrationPage.locator("#registerTab").click();
  await registrationPage.locator("#registerDisplayName").fill(`E2E Viewer ${projectKey}`);
  await registrationPage.locator("#registerUsername").fill(registerUser);
  await registrationPage.locator("#registerPassword").fill(registerPassword);
  await registrationPage.locator("#registerConfirmPassword").fill(registerPassword);
  await registrationPage.locator("#registerForm button[type=submit]").click();
  await expect(registrationPage.locator("#accountPanel")).toBeVisible();
  await registrationPage.locator("#accountTab").click();
  await registrationPage.locator("#username").fill(registerUser);
  await registrationPage.locator("#password").fill(registerPassword);
  await registrationPage.locator("#loginSubmit").click();
  await expect(registrationPage).toHaveURL(/dashboard\.action/);
  await registrationPage.goto("/admin/users.action");
  await expect(registrationPage.locator("body")).toContainText("403");
  if ((page.viewportSize()?.width || 1440) <= 768) {
    await registrationPage.goto("/dashboard.action");
    const toggle = registrationPage.locator("#sidebarToggle");
    await expect(toggle).toBeVisible();
    await toggle.click();
    await expect(registrationPage.locator("body")).toHaveClass(/sidebar-open/);
    await registrationPage.keyboard.press("Escape");
    await expect(registrationPage.locator("body")).not.toHaveClass(/sidebar-open/);
  }
  await registrationContext.close();

  const sessionContext = await context.browser().newContext({
    viewport: page.viewportSize()
  });
  const sessionPage = await sessionContext.newPage();
  await sessionPage.goto("/auth/login.action");
  const beforeCookies = await sessionContext.cookies();
  const beforeSession = beforeCookies.find((cookie) => cookie.name === "JSESSIONID");
  await sessionPage.locator("#username").fill(DEMO.admin[0]);
  await sessionPage.locator("#password").fill(DEMO.admin[1]);
  await sessionPage.locator("#loginSubmit").click();
  await expect(sessionPage).toHaveURL(/dashboard\.action/);
  const afterCookies = await sessionContext.cookies();
  const afterSession = afterCookies.find((cookie) => cookie.name === "JSESSIONID");
  expect(beforeSession?.value).toBeTruthy();
  expect(afterSession?.value).toBeTruthy();
  expect(afterSession.value).not.toBe(beforeSession.value);
  await logout(sessionPage);
  await sessionPage.locator("#username").fill("disabled1");
  await sessionPage.locator("#password").fill("Disabled@123");
  await sessionPage.locator("#loginSubmit").click();
  await expect(sessionPage.locator(".alert-danger")).toContainText("账号");
  await sessionContext.close();

  await login(page, DEMO.clerk);
  await assertNoHorizontalOverflow(page, "declarations list");
  await page.goto("/declarations/create.action?typeId=1");
  await assertNoHorizontalOverflow(page, "declaration form");
  await page.locator('button[name="action"][value="submit"]').click();
  await expectErrorSummary(page, "taxpayerId");
  await expect(page.locator("#periodStart")).toHaveValue(/2026-\d{2}-\d{2}/);

  const withdrawnId = await saveDeclaration(
    page, taxpayerId, "2026-11-01", "2026-11-30", "draft"
  );
  await expect(page).toHaveURL(new RegExp(`id=${withdrawnId}`));
  await page.locator('form[action$="/declarations/submit.action"] button').click();
  await expect(page.locator(".status-badge")).toContainText("待审核");
  await page.locator('form[action$="/declarations/withdraw.action"] button').click();
  await expect(page.locator(".status-badge")).toContainText("已撤回");

  const approveId = await saveDeclaration(
    page, taxpayerId, "2026-10-01", "2026-10-31", "submit"
  );
  const returnId = await saveDeclaration(
    page, taxpayerId, "2026-09-01", "2026-09-30", "submit"
  );

  const approvedDraftId = await saveDeclaration(
    page, taxpayerId, "2026-10-01", "2026-10-31", "draft"
  );
  await page.goto(`/declarations/edit.action?id=${approvedDraftId}`);
  await page.locator("#periodStart").fill("2026-10-01");
  await page.locator("#periodEnd").fill("2026-10-31");
  await page.evaluate(() => {
    const input = document.querySelector("#field_sales_amount");
    input.type = "text";
    input.value = "not-a-number";
  });
  await page.locator('button[name="action"][value="submit"]').click();
  await expectErrorSummary(page, "field_sales_amount");
  await expect(page.locator("#field_sales_amount")).toHaveValue("not-a-number");

  await page.goto("/declarations/create.action?typeId=1");
  await page.locator("#taxpayerId").selectOption("1");
  await page.locator("#periodStart").fill("2026-06-01");
  await page.locator("#periodEnd").fill("2026-06-30");
  await page.locator('button[name="action"][value="submit"]').click();
  await expectErrorSummary(page, "field_sales_amount");
  await expect(page.locator("#periodStart")).toHaveValue("2026-06-01");

  const disabledDraftId = await saveDeclaration(
    page, taxpayerId, "2026-08-01", "2026-08-31", "draft"
  );

  await logout(page);
  await login(page, DEMO.reviewer);
  await page.goto(`/reviews/detail.action?id=${returnId}`);
  await assertNoHorizontalOverflow(page, "review detail");
  await page.locator('form[action$="/reviews/return.action"] button[type=submit]').click();
  await expectErrorSummary(page, "returnComment");
  await page.locator("#returnComment").fill("E2E 退回意见：请补充资料");
  await page.locator('form[action$="/reviews/return.action"] button[type=submit]').click();
  await expect(page).toHaveURL(/reviews\/pending\.action/);
  await page.goto(`/reviews/detail.action?id=${approveId}`);
  await page.locator("#approveComment").fill("E2E 审核通过");
  await page.locator('form[action$="/reviews/approve.action"] button[type=submit]').click();
  await expect(page).toHaveURL(/reviews\/pending\.action/);

  await logout(page);
  await login(page, DEMO.clerk);
  const duplicateId = await saveDeclaration(
    page, taxpayerId, "2026-10-01", "2026-10-31", "draft"
  );
  expect(duplicateId).toBeGreaterThan(0);
  await page.goto(`/declarations/edit.action?id=${duplicateId}`);
  await page.locator('button[name="action"][value="submit"]').click();
  await expectErrorSummary(page, "periodEnd");
  await expect(page.locator("#periodStart")).toHaveValue("2026-10-01");

  await logout(page);
  await login(page, DEMO.admin);
  await page.goto(`/taxpayers.action?keyword=${encodeURIComponent(taxpayerCode)}`);
  await page.locator("tr", { hasText: taxpayerCode })
    .locator('form[action$="/taxpayers/status.action"] button').click();
  await expect(page.locator("tr", { hasText: taxpayerCode })).toContainText("停用");
  await logout(page);

  await login(page, DEMO.clerk);
  await page.goto(`/declarations/edit.action?id=${disabledDraftId}`);
  await page.locator('button[name="action"][value="draft"]').click();
  await expectErrorSummary(page, "taxpayerId");
  await expect(page.locator("#taxpayerId")).toHaveValue(String(taxpayerId));

  await logout(page);
  await login(page, DEMO.analyst);
  await page.goto("/statistics/overview.action?months=6");
  await assertNoHorizontalOverflow(page, "statistics");
  await expect(page.locator("#trendChart")).toBeVisible();
  await page.goto("/search/declarations.action");
  await assertNoHorizontalOverflow(page, "search");
  await page.locator("#keyword").fill("' OR 1=1 --");
  await page.locator('form[action$="/search/declarations.action"] button[type=submit]').click();
  await expect(page.locator("body")).not.toContainText("SQLException");
  await expect(page.locator("body")).toContainText("综合查询");
  const csrf = await page.locator('input[name="csrfToken"]').first().inputValue();
  const csvResponse = await context.request.post("/search/export.action", {
    form: { csrfToken: csrf, status: "APPROVED", sort: "newest" }
  });
  expect(csvResponse.status()).toBe(200);
  expect(csvResponse.headers()["content-type"]).toContain("text/csv");
  const csvBytes = Buffer.from(await csvResponse.body());
  expect(Array.from(csvBytes.subarray(0, 3))).toEqual([0xef, 0xbb, 0xbf]);
  const missingCsrf = await context.request.post("/search/export.action", {
    form: { status: "APPROVED" }
  });
  expect(missingCsrf.status()).toBe(403);
});

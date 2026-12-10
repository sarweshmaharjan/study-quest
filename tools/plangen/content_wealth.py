# Bonus quest line: Wealth Builder (researched December 2026, Nepal context).
# Complements Financial Literacy (budgeting, tax basics, NEPSE, mutual funds, allocation, retirement live there).
# This line is about GROWING wealth: income, foreign-currency earnings, equity, and putting money to work.
# Educational, not financial advice. Rules and rates change every fiscal year: confirm on IRD, NRB and SEBON.
# Every URL below came from a live search result in December 2026, not from memory.
from content_bonus import mk
from content_sources import L
import content_other

NRB_MACRO = L("NRB: macroeconomic situation, three months of 2026/27", "https://www.nrb.org.np/red/current-macroeconomic-and-financial-situation-english-based-on-three-months-data-of-2026-27/")
DEPOSIT_RATE = L("Inflation exceeds the central bank's forecast (deposit and lending rates)", "https://myrepublica.nagariknetwork.com/news/inflation-exceeds-central-banks-forecast-94-26.html", "blog")
WAGES = L("Inflation rises to 6.37% (wage index up 10.75%)", "https://thehimalayantimes.com/business/inflation-rises-to-637-as-food-and-transport-prices-climb", "blog")
SLABS = L("Budget 2083/84: tax threshold Rs 10 lakh, top rate 29%", "https://www.sharesansar.com/newsdetail/nepal-budget-208384-personal-income-tax-threshold-raised-to-rs-10-lakh-maximum-rate-cut-to-29-2026-05-29", "blog")
IT_EXPORT = L("IT service exports: tax incentives in Budget 2083/84", "https://www.nepalsaas.com/news/it-export-tax-nepal-budget-2083-84/", "blog")
FOREIGN_INCOME = L("Foreign income and remittance tax in Nepal", "https://kharchapatra.com/blog/foreign-income-remittance-tax-nepal", "blog")
BUDGET_BRIEF = L("NBSM: Nepal Budget 2083/84 highlights", "https://nbsm.com.np/uploads/large/1781072196189564.pdf")
SWEAT = L("Budget 2083/84: 50% IT export exemption, 100% sweat-equity exemption", "https://ekantipur.com/business/2026/05/29/en/announcement-of-50-percent-tax-exemption-on-information-technology-service-exports-11-42.html", "blog")
ESOP = L("Employee stock option plans in Nepal", "https://pioneerlaw.com/?p=1467", "blog")
SWEAT_TAX = L("IT industry asks to tax sweat equity at sale, not at vesting", "https://kathmandupost.com/money/2026/04/27/it-industry-urges-double-taxation-avoidance-expansion-tax-reforms-to-attract-global-investment", "blog")
STARTUP = L("Nepal's ICT budget: startup tax holiday and sweat equity", "https://www.b360nepal.com/detail/26031/nepals-ict-budget-the-road-to-2035", "blog")
MF_BOOM = L("Mutual fund boom in Nepal: wealth tool or operator trap?", "https://www.sharesansar.com/newsdetail/mutual-fund-boom-in-nepal-wealth-tool-or-operator-trap-2026-12-07", "blog")
MF_MATURED = L("How matured mutual funds performed in Nepal", "https://www.sharesansar.com/newsdetail/how-matured-mutual-funds-performed-in-nepal-a-dividend-trend-study-2026-05-20", "blog")
DEBENTURES = L("Debentures in Nepal: fixed returns in an uncertain market", "https://www.sharesansar.com/newsdetail/debentures-in-nepal-fixed-returns-in-an-uncertain-market-2026-06-24", "blog")
NEPSE_MACRO = L("Third month of FY 2083/84: a quick macro summary (NEPSE, inflation, USD rate)", "https://www.sharesansar.com/newsdetail/how-did-we-perform-as-a-nation-in-third-month-of-fiscal-year-208384-a-quick-macroeconomic-summary-2026-11-19", "blog")
OUTWARD = L("NRB eases outward investment (USD 20,000 for companies)", "https://www.mondaq.com/inward-foreign-investment/1727272/nrb-eases-equity-inflows-repatriation-and-outward-investment", "blog")
GO_GLOBAL = L("It's time to go global (the 1964 investment-abroad ban)", "https://kathmandupost.com/columns/2026/01/25/it-s-time-to-go-global", "blog")
NEGOTIATE_SKIP = L("Most job seekers skip negotiation and pay a high price", "https://anderson-review.ucla.edu/most-job-seekers-skip-negotiation-and-pay-a-high-price/", "blog")
ANCHOR = L("Salary expectations and the anchoring effect", "https://www.pon.harvard.edu/daily/business-negotiations/meet-your-salary-expectations/", "blog")
FIRST_OFFER = L("Power and negotiation: when to make the first offer", "https://www.pon.harvard.edu/daily/batna/power-and-negotiation-advice-on-first-offers", "blog")
SENIOR_PAY = L("AI makes code cheap, and engineers more expensive", "https://builtin.com/articles/senior-hiring-software-engineering", "blog")

WEALTH = mk("wb", "Wealth Building", [
 [  # Stage 1: grow your income, the biggest lever
  ("Income is the biggest lever", "Explain why raising income beats cutting costs for a mid-career engineer.",
   ["Wealth grows from the gap between income and spending, invested over time.",
    "Cutting costs has a floor; income has no fixed ceiling.",
    "Nepal's salary and wage index rose 10.75% year on year in mid-October 2026, against 6.37% consumer inflation.",
    "A raise only builds wealth if spending does not rise with it."],
   ["savings gap", "human capital", "real income", "lifestyle creep"],
   "Free: list your last 3 raises and how much of each you invested versus spent.",
   [WAGES, NRB_MACRO]),
  ("Know your market value", "Benchmark your pay and find the next step up.",
   ["Compare total compensation, not base salary: bonus, equity, retirement contributions, leave.",
    "Benchmark against the market you can reach, including remote roles paid in foreign currency.",
    "Senior and staff roles grow in demand as AI makes code cheap; scope and judgment set pay.",
    "A promotion raises your base for every future raise, so it compounds."],
   ["total compensation", "market rate", "scope", "promotion"],
   "Free: collect 5 salary data points for your level (local and remote) and place yourself on the range.",
   [SENIOR_PAY]),
  ("Negotiating pay", "Prepare and run a salary negotiation with evidence.",
   ["Most candidates accept the first offer, even in well-paid fields, and leave money on the table.",
    "The first number anchors the talk; research links the first offer to the final agreement.",
    "A strong alternative (BATNA) makes it safer to name the first number.",
    "Negotiate the package: base, title, scope, review date, learning budget, remote days."],
   ["anchoring", "first offer", "BATNA", "package"],
   "Free: write your target, walk-away number and alternatives before your next review or offer.",
   [NEGOTIATE_SKIP, ANCHOR, FIRST_OFFER]),
  ("Earning in foreign currency", "Understand the rules for IT income paid from abroad.",
   ["Nepal taxes individuals who export IT services at a 5% final rate when the money arrives in foreign currency through formal banking channels.",
    "Budget 2083/84 cut the corporate IT export exemption from 75% to 50%; confirm limits for individuals each year.",
    "Use a PAN-linked bank account, keep contracts and invoices, and track the exchange rate on the day of receipt.",
    "Check your employment contract for side-work and IP clauses before you take outside clients."],
   ["service export", "final tax", "formal banking channel", "PAN"],
   "Free: draft the paper trail for one foreign client: contract, invoice, bank inflow, tax deducted.",
   [IT_EXPORT, FOREIGN_INCOME, content_other.IRD]),
 ],
 [  # Stage 2: turn skills into assets
  ("Side income from your skills", "Pick a side income that fits your time and your contract.",
   ["Consulting trades hours for money: quick to start, capped by your time.",
    "Products (apps, templates, courses) take longer but earn while you sleep.",
    "Start with one paying customer before you build anything big.",
    "Protect your main income: no conflict of interest, no use of employer code or data."],
   ["consulting", "product income", "conflict of interest", "first customer"],
   "Free: write 3 offers you could sell from your skills and the first customer for each.",
   [IT_EXPORT]),
  ("Leverage: code and content", "Choose work that keeps paying after you stop working on it.",
   ["Labour, capital, code and media are the main forms of leverage; code and media cost little to copy.",
    "Recurring revenue (subscriptions) compounds; one-off sales restart at zero each month.",
    "Nepal gives eligible startups an income tax holiday (five years for turnover up to Rs 100 million, per the 2082/83 budget).",
    "Ship small, measure, and keep what earns."],
   ["leverage", "recurring revenue", "startup tax holiday", "distribution"],
   "Free: price one small paid feature or product idea and estimate how many buyers covers a month of costs.",
   [STARTUP, BUDGET_BRIEF]),
  ("Equity: ESOPs and sweat equity", "Value equity offers and understand the Nepal rules.",
   ["An ESOP defines a vesting period and an exercise price; unvested equity is not yet yours.",
    "Private-company equity is illiquid: value it at a discount and never count it as cash.",
    "Budget 2083/84 exempts 100% of sweat equity received by IT sector workers from taxable income.",
    "Industry groups still ask to tax sweat equity at sale rather than at grant or vesting, because early tax hurts liquidity."],
   ["ESOP", "vesting", "sweat equity", "liquidity"],
   "Free: value a sample equity offer three ways: zero, a modest exit, a strong exit.",
   [ESOP, SWEAT, SWEAT_TAX]),
  ("Save the raise", "Stop lifestyle creep with automatic rules.",
   ["Lifestyle creep: spending rises with income, so the savings gap stays the same.",
    "Rule: invest at least half of every raise before you see it.",
    "Automate on payday: SIP, retirement contribution, then spending money.",
    "Review fixed costs yearly; one fixed cost cut keeps paying every month."],
   ["lifestyle creep", "automation", "pay yourself first", "fixed costs"],
   "Free: set a standing instruction that moves half of your next raise into an investment on payday.",
   []),
 ],
 [  # Stage 3: make money work in Nepal
  ("Real returns right now", "Check whether your savings grow after inflation.",
   ["Mid-October 2026: weighted average deposit rate 3.07%, consumer inflation 6.37%.",
    "Real return is roughly the nominal return minus inflation, so most deposits lose purchasing power now.",
    "Tax on interest makes the real return lower still.",
    "Keep only the emergency fund and near-term money in deposits; long-term money needs growth assets."],
   ["real return", "deposit rate", "inflation", "purchasing power"],
   "Free: compute the after-tax, after-inflation return of each account you hold.",
   [DEPOSIT_RATE, NRB_MACRO]),
  ("Mutual funds and SIPs, done right", "Choose a fund on evidence, not on the bank counter.",
   ["SIP funds put about 75 to 80% of money into shares, so a flat market gives flat returns.",
    "Of the 14 closed-end schemes that had matured by May 2026, 11 beat the NEPSE index.",
    "Most fund managers are bank subsidiaries, so a branch may push its own fund: compare returns and charges first.",
    "Judge a fund over a full market cycle, not one year."],
   ["SIP", "NAV", "expense", "market cycle"],
   "Free: compare 3 open-ended funds on 3-year return, charges and manager; write why you would pick one.",
   [MF_BOOM, MF_MATURED, content_other.SEBON]),
  ("Debentures and fixed income", "Use debentures for steady income and know their risks.",
   ["A debenture is a loan to the issuer: you receive a fixed coupon and the face value at maturity.",
    "Coupons are usually above fixed deposit rates.",
    "Trading volume is low, so plan to hold to maturity.",
    "The risk is the issuer's health: check its capital and bad-loan ratios."],
   ["debenture", "coupon", "maturity", "credit risk"],
   "Free: pick one listed debenture and note its coupon, maturity, issuer health and what you would earn after tax.",
   [DEBENTURES]),
  ("Concentration risk: job, land, country", "Spot where all your eggs sit in one basket.",
   ["Your salary, your house or land and your shares may all depend on one economy and one currency.",
    "NEPSE rose from 2487 to 2634 between mid-October 2025 and 2026; one market can stay flat for years.",
    "The 1964 Act Restricting Investment Abroad still limits individuals, with narrow exceptions such as funds earned abroad; from December 2025 companies may invest up to USD 20,000 abroad without NRB approval.",
    "Spread risk with the means you have: skills paid in foreign currency, several asset types, and a strong emergency fund."],
   ["concentration risk", "currency risk", "outward investment", "diversification"],
   "Free: draw your wealth map: what share depends on your employer, on land, on NEPSE and on NPR.",
   [NEPSE_MACRO, OUTWARD, GO_GLOBAL]),
 ],
 [  # Stage 4: your wealth system
  ("The wealth equation", "Model net worth from income, savings rate, return and time.",
   ["Future wealth depends on income, savings rate, real return and years.",
    "Early on, savings rate and income growth matter more than return.",
    "Later, return and time dominate, so protect against big losses.",
    "Model a slow, a base and a fast case; plan on the slow one."],
   ["savings rate", "real return", "time horizon", "scenario"],
   "Free: build a 10-year net worth model in your expense tracker or a sheet with three scenarios.",
   [NRB_MACRO]),
  ("Protect the downside", "Avoid the losses that undo years of growth.",
   ["A 50% loss needs a 100% gain to recover, so avoiding ruin comes first.",
    "Households are moving away from cooperatives and other options that lost their shine; check the regulator and the audit before you deposit.",
    "Insurance and an emergency fund keep a shock from forcing you to sell investments.",
    "Promised high, fixed returns with no clear source are a warning sign."],
   ["ruin", "counterparty risk", "emergency fund", "red flag"],
   "Free: list every place your money sits and the regulator that supervises each one.",
   [MF_BOOM, content_other.SEBON]),
  ("Compounding skills", "Invest in skills that raise your market value fastest.",
   ["Your future earnings are your largest asset early in a career.",
    "Pick skills the market pays for now: cloud, AI-native engineering, leadership.",
    "Certifications open doors; shipped results and written impact stories close offers.",
    "Spend a fixed share of time and income on learning, like any other investment."],
   ["human capital", "market value", "impact story", "learning budget"],
   "Free: pick the one skill that would raise your pay most in 12 months and plan 3 quests for it.",
   [SENIOR_PAY]),
  ("Capstone: your 5-year wealth plan", "Write a plan you can review every quarter.",
   ["Income: target pay, promotion date, foreign-currency or side income goal.",
    "Saving: savings rate target and the 'save the raise' rule.",
    "Investing: allocation across deposits, debentures, funds and shares, with rebalancing dates.",
    "Protection and review: emergency fund, insurance, quarterly check of the numbers."],
   ["wealth plan", "allocation", "rebalancing", "quarterly review"],
   "Free: write a 2-page wealth plan (numbers stay private, in your own notes, not in this app).",
   [content_other.IRD, content_other.SEBON]),
 ],
])

EXPLAIN = {
 "wb-01": [
  "growth[YEARS]: Wealth grows from the savings gap between income and spending, invested over time. A larger gap each year compounds into much more wealth.",
  "scale[CUT COSTS, RAISE INCOME]: Cutting costs has a floor. Raising income has no fixed ceiling, so for most engineers it is the larger lever.",
  "versus[WAGE INDEX, INFLATION]: In mid-October 2026, Nepal's wage index rose 10.75% and inflation 6.37%. Real income grew only for people whose pay kept pace.",
 ],
 "wb-02": [
  "layers[BASE, BONUS, EQUITY, BENEFITS]: Total compensation has several layers. Compare offers on all of them, not on base salary alone.",
  "scale[SCOPE, PAY]: Pay follows scope and judgment. A promotion raises the base for every future raise, so its value compounds.",
 ],
 "wb-03": [
  "flow[YOU, EMPLOYER, FIRST OFFER, COUNTER]: The first number anchors the negotiation. Research links the first offer to the final agreement.",
  "gate[OFFER, WALK-AWAY, ACCEPT]: Decide your walk-away number before the talk. A strong BATNA lets you name the first number with less risk.",
  "versus[SALARY ONLY, PACKAGE]: Negotiate the whole package. Title, scope, review date and remote days can be worth more than a small salary gain.",
 ],
 "wb-04": [
  "flow[CLIENT, BANK, USD, NPR]: A foreign client pays in foreign currency into a PAN-linked bank account. The bank converts it and deducts the service export tax.",
  "versus[SERVICE EXPORT, SALARY]: Nepal taxes IT service export income at a 5% final rate through formal banking channels. Local salary uses the normal slabs.",
  "gate[SIDE WORK, CONTRACT, CLIENT]: Read your employment contract before you take a client. Side-work and IP clauses decide what you may sell.",
 ],
 "wb-05": [
  "versus[CONSULTING, PRODUCT]: Consulting pays quickly but stops when you stop. A product earns after you build it, but it pays slowly at first.",
  "sequence[OFFER, FIRST CUSTOMER, BUILD]: Sell one offer to one paying customer first. Then build, because a buyer proves demand better than a plan.",
 ],
 "wb-06": [
  "fanout[CODE, STORE, USER, PAYMENTS]: Code is leverage: one build serves many users at the same time. Recurring revenue then arrives without new work for each sale.",
  "scale[RECURRING, ONE-OFF]: Recurring revenue compounds month after month. One-off sales restart at zero each month.",
 ],
 "wb-07": [
  "sequence[GRANT, VESTING, EXERCISE, SALE]: Equity becomes yours step by step. Unvested equity is a promise, and illiquid equity is not cash.",
  "gate[SWEAT EQUITY, IT SECTOR, EXEMPT]: Budget 2083/84 exempts 100% of sweat equity that IT sector workers receive from taxable income.",
  "scale[UPSIDE, LIQUIDITY]: Private equity can grow a lot but cannot be sold easily. Value it at a discount in every plan.",
 ],
 "wb-08": [
  "versus[CREEP, SAVE THE RAISE]: Lifestyle creep spends each raise, so the savings gap stays flat. The save-the-raise rule invests half of each raise first.",
  "sequence[PAYDAY, SIP, RETIREMENT, SPENDING]: Automation runs on payday. Investments leave first, and you spend what remains.",
 ],
 "wb-09": [
  "versus[DEPOSIT RATE, INFLATION]: In mid-October 2026, the average deposit rate was 3.07% and inflation 6.37%. The real return on most deposits was negative.",
  "branch[MONEY, EMERGENCY, NEAR-TERM, LONG-TERM]: Sort each rupee by when you need it. Only emergency and near-term money belongs in deposits.",
 ],
 "wb-10": [
  "split[SIP, FUND, SHARES]: A SIP puts about 75 to 80% of your money into shares. A flat market therefore gives flat fund returns.",
  "gate[FUND, EVIDENCE, BUY]: Pick a fund on its full-cycle return and charges. A bank branch may push its own group's fund.",
 ],
 "wb-11": [
  "flow[YOU, ISSUER, PRINCIPAL, COUPON]: A debenture is a loan to the issuer. The issuer pays a fixed coupon and returns the face value at maturity.",
  "scale[COUPON, LIQUIDITY]: Debenture coupons usually beat fixed deposits. Trading volume is low, so plan to hold each one to maturity.",
 ],
 "wb-12": [
  "layers[JOB, LAND, NEPSE, NPR]: Your salary, land and shares can all depend on one economy and one currency. That stack is concentration risk.",
  "gate[RUPEES, NRB RULES, ABROAD]: A 1964 Act still limits investment abroad by individuals, with narrow exceptions. Since December 2025, companies may invest up to USD 20,000 abroad without NRB approval.",
 ],
 "wb-13": [
  "growth[YEARS]: Net worth grows from income, savings rate, real return and time. Early on, savings rate and income growth matter most.",
  "scale[SAVINGS RATE, RETURN]: Later, return and time dominate. Model slow, base and fast scenarios, and plan on the slow one.",
 ],
 "wb-14": [
  "versus[50% LOSS, 100% GAIN]: A 50% loss needs a 100% gain to recover. Avoiding ruin protects more wealth than chasing a high return.",
  "gate[DEPOSIT, REGULATOR, AUDIT]: Check the regulator and the latest audit before you deposit anywhere. A promised high, fixed return with no clear source is a red flag.",
 ],
 "wb-15": [
  "growth[YEARS]: Human capital is your largest asset early in a career. Skills that the market pays for raise every future paycheck.",
  "sequence[SKILL, PROOF, OFFER]: Learn the skill, show proof with shipped results, then use the proof in your next pay talk.",
 ],
 "wb-16": [
  "layers[INCOME, SAVING, INVESTING, PROTECTION]: The wealth plan has four layers. Each layer states a number and a rule that you can check.",
  "loop[MEASURE, REVIEW, REBALANCE]: Review the plan each quarter. Measure the savings rate and net worth, then rebalance to your allocation.",
 ],
}

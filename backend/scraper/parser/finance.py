import re
from bs4 import BeautifulSoup
from pydantic import BaseModel


# Models

class FeeEntry(BaseModel):
    """A single fee category row from the finance table."""
    category:    str       # e.g. "ACCOMMODATION FEE"
    outstanding: str       # raw display value, e.g. "0.00" or "(240.00)"
    amount:      float     # parsed numeric value, always positive
    is_excess:   bool      # True when amount is wrapped in parentheses (credit)


class FinanceResponse(BaseModel):
    """Structured response from the iZone finance page."""
    fees:              list[FeeEntry]
    total_outstanding: float   # sum of debit amounts
    total_excess:      float   # sum of credit amounts


# Helpers

_AMOUNT_RE = re.compile(r"[\d,]+\.?\d*")


def _parse_amount(text: str) -> tuple[float, bool]:
    """
    Parse an amount string from the finance table.

    Parenthesised values like ``(240.00)`` represent an excess (credit).
    Plain values like ``0.00`` or ``1,250.00`` represent outstanding (debit).

    Returns:
        A (amount, is_excess) tuple.
    """
    is_excess = "(" in text and ")" in text

    match = _AMOUNT_RE.search(text)
    if match:
        amount = float(match.group().replace(",", ""))
    else:
        amount = 0.0

    return amount, is_excess


# Parser

def parse_finance(html: str) -> FinanceResponse:
    """
    Parses the izone finance page for fee outstanding/excess data.

    Selector: table.table-bordered-print
    XPath:    /html/body/div/div[8]/div[3]/div/div/table

    The target table uses class ``table table-bordered table-bordered-print``
    with header row class ``printThead yata`` and data rows of class
    ``yaha good`` containing fee category and amount.

    Structure:
        <table class="table table-bordered table-bordered-print">
          <thead class="izoneThead">
            <tr class="printThead yata">
              <th>Fees Category</th>
              <th>Outstanding/(Excess)</th>
            </tr>
          </thead>
          <tbody>
            <tr class="yaha good">
              <td>ACCOMMODATION FEE</td>
              <td>0.00</td>
            </tr>
            ...
          </tbody>
        </table>

    Amounts wrapped in parentheses (e.g. ``(240.00)``) denote an excess
    (credit), while plain numbers denote outstanding (debit).
    """
    soup = BeautifulSoup(html, "lxml")

    # Primary selector: the specific print-style table
    table = soup.select_one("table.table-bordered-print")
    if not table:
        # Fallback: any bordered table on the page
        table = soup.select_one("table.table-bordered")
    if not table:
        return FinanceResponse(fees=[], total_outstanding=0.0, total_excess=0.0)

    # Data rows have class "yaha good" — empty spacer rows have only "yaha"
    # Note: lxml may not always produce a <tbody> wrapper, so select directly from table
    rows = table.select("tr.good")
    entries: list[FeeEntry] = []
    total_outstanding = 0.0
    total_excess = 0.0

    for row in rows:
        cols = row.find_all("td")
        if len(cols) < 2:
            continue

        category = cols[0].get_text(strip=True)
        raw_amount = cols[1].get_text(strip=True)
        amount, is_excess = _parse_amount(raw_amount)

        entries.append(FeeEntry(
            category=category,
            outstanding=raw_amount,
            amount=amount,
            is_excess=is_excess,
        ))

        if is_excess:
            total_excess += amount
        else:
            total_outstanding += amount

    return FinanceResponse(
        fees=entries,
        total_outstanding=round(total_outstanding, 2),
        total_excess=round(total_excess, 2),
    )

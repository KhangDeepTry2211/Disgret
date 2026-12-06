# UI contract (033)

| Route | Screen |
|---|---|
| `/terms` | current term, past terms, start button |
| `/terms/new` | setup then plan ("Chốt N mục tiêu", "Bắt đầu học kỳ") |
| `/terms/midterm/:subject` | midterm score, needed final, keep or lower |
| `/terms/final/:subject` | final score, confirm, result and remark |
| `/milestones` | pursuing and achieved, add button |
| `/milestones/new` | form |
| `/milestones/done/:id` | celebration, photo, delete photo |

Tiến độ shows two cards, "Mục tiêu học kỳ" and "Cột mốc", above its content and in its empty
state. An unknown id leads back to the list. Reminder notifications (channel `diji_plan`, ids 8000
to 8099) open Tiến độ.

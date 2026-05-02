require "Items/ProceduralDistributions"

local journals = {
    "BetterJournal.JournalBlack",
    "BetterJournal.JournalBrown",
    "BetterJournal.SpringJournalBlack",
    "BetterJournal.SpringJournalBrown",
}

local targets = {
    {name="BookstoreMisc", weight=2},
    {name="BookstoreStationery", weight=2},
    {name="ClassroomDesk", weight=1},
    {name="DeskGeneric", weight=1},
    {name="LibraryBooks", weight=1},
    {name="LibraryCounter", weight=1},
    {name="LivingRoomShelf", weight=0.5},
    {name="OfficeDesk", weight=1},
    {name="OfficeDeskHome", weight=1},
}

local function addItem(listName, itemName, weight)
    local distribution = ProceduralDistributions.list[listName]
    if not distribution or not distribution.items then
        return
    end
    table.insert(distribution.items, itemName)
    table.insert(distribution.items, weight)
end

for i = 1, #targets do
    local target = targets[i]
    for j = 1, #journals do
        addItem(target.name, journals[j], target.weight)
    end
end

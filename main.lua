local sex = require 'shapesex'
local  Width, Height = 1000, 1000

local itemCapacity = 4
local points = {}

local world = sex.newWorld(Width, Height)

function love.keypressed(key)

    local function greaterThan()

    end

    if key == "r" then
        love.event.quit('restart')
    end

    if key == "space" then
    local point = {}
    world:add(point, sex.newPolygonShape(
    {16, 10,
     32, 32,
     0, 32},
    32, 32
    ), love.mouse.getX(), love.mouse.getY())
        table.insert(points, point)
    end

    if key == "lshift" then
        local point = table.remove(points, 1)

        if point ~= nil then
            print("LIFE")
            world:remove(point)
        end
    end

end

function love.load()


   
end

local rangeRect = sex.newRectangleRange(0, 0, 200, 100)

function love.update(dt)

   range = rangeRect
end

function love.draw()

    world:show()


    --DRAWING RANGE RECTANGLE
     range = rangeRect

    local mx, my = love.mouse.getPosition()
    range.x = mx
    range.y = my

    if range.draw then
        love.graphics.setColor(1, 0, 1, 1)
        range:draw()
        love.graphics.setColor(1, 1, 1, 1)
    end



    --local trees = quadTree:getIntersecting(range)

    local pointsToDraw = {}
    

    if trees ~= nil then
        print(#trees)
        for i=1, #trees do
            local tree = trees[i]

            love.graphics.setColor(1, 1, 0)
            tree.boundary:draw()
            love.graphics.setColor(1, 1, 1)
        end
    end
    if trees ~= nil then
        for i=1, #trees do
            print("FOUND SOMETHING")
            local tree = trees[i]
            local items = tree:getItems()

            for y=1, #items do
                local itemToAdd = items[y]

                local foundItem = false
                for x =1, #pointsToDraw do
                    local itemToCheck = pointsToDraw[x]

                    if itemToCheck == itemToAdd then
                        foundItem = true
                    end
                end

                if foundItem == false then
                    table.insert(pointsToDraw, itemToAdd)
                end

            end

        end
    end

        local others = world:queryRange(range)
    --DRAW POINTS
        for i=1, #others do
            local other = others[i]
            other:draw()
            love.graphics.setColor(1, 1, 1)
        end

            require 'debugchart':DrawDebugMessage(10, 10, 0, 16)
end
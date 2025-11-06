local sex = {}
local debugChart = require 'debugchart'


local function getBoundingBoxWorldRect(body)
 local x, y, w, h
            local points = body.shape.verticies
            --Fucking backasswards way of doing this instead of using vectors but whatevers
            --its my collision system
            local xtable = {}
            local ytable = {}

            --Seperate points into x and y tables
            for i=1, #points do
                local currentPoint = points[i]
                local newPoint 
                if i%2 ~= 0 then
                    newPoint = currentPoint
                    table.insert(xtable, newPoint)
                else
                    newPoint = currentPoint
                    table.insert(ytable, newPoint)
                end
                
            end

            --FIND X of the BOX
            local smallestX = xtable[1]
            for i=1, #xtable do
                if xtable[i] < smallestX then
                    smallestX = xtable[i]
                end 
            end
            x = smallestX

            --Do the same but for ytable
            local smallestY = ytable[1]
            for i=1, #ytable do
                if ytable[i] < smallestY then
                    smallestY = ytable[i]
                end 
            end
            y = smallestY

            --Now we move onto width and find the biggest X
            local biggestX = xtable[1]
            for i=1, #xtable do
                if xtable[i] > biggestX then
                    biggestX = xtable[i]
                end 
            end
            w = biggestX - x

            --And lastly get the biggest Y for height
            local biggestY = ytable[1]
            for i=1, #ytable do
                if ytable[i] > biggestY then
                    biggestY = ytable[i]
                end 
            end
            h = biggestY - y

            return x + body.x, y + body.y, w, h
end

local function getBoundingBoxWorldCirc(body)
    local x, y, w, h
    local sx, sy = body.shape.x, body.shape.y
    local sr = body.shape.r

    x = sx - sr
    y = sy - sr
    w = sx + sr * 2
    h = sy + sr * 2
    return x + body.x, y + body.y, w, h
end

function sex.newQuadTree(capacity, boundary)
    local tree = {}
    tree.gen = 1
    tree.type = 'NW'
    tree.capacity = capacity
    tree.boundary = boundary
    tree.items = {}


    tree.parent = nil
    tree.northWest = nil
    tree.northEast = nil
    tree.southWest = nil
    tree.southEast = nil

    function tree:getIntersecting(_range, intersects)
        local range = _range
        local intersects = intersects or {}
        print(intersects)

        if range:intersects(self.boundary) == false then
           

            if self.northWest ~= nil then
                self.northWest:getIntersecting(range, intersects)
                self.northEast:getIntersecting(range, intersects)
                self.southWest:getIntersecting(range, intersects)
                self.southEast:getIntersecting(range, intersects)
            else
                table.insert(intersects, self)
                print("AMOUNT FOUND: "..#intersects)
                return intersects
            end
        else
             return intersects
        end
        return intersects
    end

    function tree:getItems()
        return self.items
    end

    function tree:insert(item)

        if self.boundary:containsItem(item) == false then
            return false
        end

        if #self.items < self.capacity and self.northWest == nil then
            table.insert(self.items, item)
            return true
        else
            if self.northWest == nil then
                self:subdivide()
            end
            if self.northWest:insert(item) then
                return true
            end
            if self.northEast:insert(item) then
                return true
            end
            if self.southWest:insert(item) then
                return true
            end
            if self.southEast:insert(item) then
                return true
            end
        return false
        end

    end

    function tree:remove(item)
        if self.boundary:containsItem(item) == false then
            return false
        end

        for i=#self.items, 1, -1 do
            if self.items[i] == item then
                table.remove(self.items, i)
            end
        end

        if self.parent ~= nil then
            local parentItems = self.parent:queryRange(self.parent.boundary)
            if #parentItems <= self.parent.capacity + 1 then
                self.parent:converge()
                return true
            end
        end

        if self.northWest ~= nil and self.northEast ~= nil and self.southWest ~= nil and self.southEast ~= nil then
            if self.northWest:remove(item) then
                return true
            end
            if self.northEast:remove(item) then
                return true
            end
            if self.southWest:remove(item) then
                return true
            end
            if self.southEast:remove(item) then
                return true
            end
        end 
    end

    function tree:getSize()
        return #self.items
    end

    function tree:converge()
        local items = self:queryRange(self.boundary)


        for i=#items, 1, -1 do
            local item = items[i]
            local itemExists = false
            for y=1, #self.items do
                local checkItem = self.items[y]
                if checkItem == item then
                    itemExists = true
                end
            end
            if itemExists == false then
                table.insert(self.items, item)
            end
        end
        self.northWest = nil
        self.northEast = nil
        self.southWest = nil
        self.southEast = nil
    end

    function tree:update(dt)
        local string = self.type..''..self.gen..': '.. self:getSize()
        debugChart:AddToChart(string)
        if self.northWest ~= nil then
            self.northWest:update()
            self.northEast:update()
            self.southWest:update()
            self.southEast:update()
        end
    end

    function tree:queryRange(_range)
        local itemsInRange = {}
        local range = _range

        if range:intersects(self.boundary) then
            return itemsInRange
        end


        for i=1, #self.items do
            local item = self.items[i]
            if range:containsItem(item) then 
                table.insert(itemsInRange, item)
            end
        end

        if self.northWest ~= nil then
            local newItems = self.northWest:queryRange(range)
            for i=1, #newItems do
                table.insert(itemsInRange, newItems[i])
            end

            local newItems = self.northEast:queryRange(range)
            for i=1, #newItems do
                table.insert(itemsInRange, newItems[i])
            end

            local newItems = self.southWest:queryRange(range)
            for i=1, #newItems do
                table.insert(itemsInRange, newItems[i])
            end

            local newItems = self.southEast:queryRange(range)
            for i=1, #newItems do
                table.insert(itemsInRange, newItems[i])
            end
        end

        return itemsInRange
    end

    function tree:subdivide()
        local parent = self.boundary

        local boundary_nw = sex.newRectangleRange(parent.x, parent.y, parent.w/2, parent.h/2)
        local items_nw = self:queryRange(boundary_nw)
        local boundary_ne = sex.newRectangleRange(parent.x + parent.w/2, parent.y, parent.w/2, parent.h/2)
        local items_ne = self:queryRange(boundary_ne)
        local boundary_sw = sex.newRectangleRange(parent.x, parent.y + parent.h/2, parent.w/2, parent.h/2)
        local items_sw = self:queryRange(boundary_sw)
        local boundary_se = sex.newRectangleRange(parent.x + parent.w/2, parent.y + parent.h/2, parent.w/2, parent.h/2)
        local items_se = self:queryRange(boundary_se)

        self.northWest = sex.newQuadTree(self.capacity, boundary_nw)
        self.northWest.items = items_nw
        self.northEast = sex.newQuadTree(self.capacity, boundary_ne)
        self.northEast.items = items_ne
        self.southWest = sex.newQuadTree(self.capacity, boundary_sw)
        self.southWest.items = items_sw
        self.southEast = sex.newQuadTree(self.capacity, boundary_se)
        self.southEast.items = items_se

        self.northWest.gen = self.gen + 1
        self.northEast.gen = self.gen + 1
        self.southWest.gen = self.gen + 1
        self.southEast.gen = self.gen + 1

        self.northWest.type = "NW"
        self.northEast.type = "NE"
        self.southWest.type = "SW"
        self.southEast.type = "SE"

        self.northWest.parent = self
        self.northEast.parent = self
        self.southWest.parent = self
        self.southEast.parent = self

        print(self:getSize())
        print("NW ITEMS: "..#items_nw)
        print("NE ITEMS: "..#items_ne)
        print("SW ITEMS: "..#items_sw)
        print("SE ITEMS: "..#items_se)
        local numGiven = 0
        local itemsToTakeAway = {}
        self.items = {}


        --Cleanup items

        print(numGiven)

        for i=1, #self.items do
            --self.northWest:insert(self.items[i])
            --self.northEast:insert(self.items[i])
            --self.southWest:insert(self.items[i])
            --self.southEast:insert(self.items[i])
        end

    end

    function tree:Show()
        self.boundary:draw()
        if self.northWest ~= nil then
            self.northWest:Show()
            self.northEast:Show()
            self.southWest:Show()
            self.southEast:Show()
        end

    end

    return tree


end


function sex.newRectangleRange(x, y, w, h)
    local rect = {}
    rect.type = "rect"
    rect.x = x
    rect.y = y
    rect.w = w
    rect.h = h
   
    function rect:containsItem(item)
        local x, y = item.x, item.y
        local bx, by = self.x, self.y
        local w, h = self.w, self.h

        if x >= bx and x <= bx+w and y >= by and y <= by+h then
            return true
        else
            return false
        end
    end

    function rect:intersects(_range)
        local x, y = self.x, self.y
        local w, h = self.w, self.h
        local xr, yr = _range.x, _range.y
        local wr, hr = _range.w, _range.h

        if (xr >= x + w) or (xr+wr <= x) or (yr >= y + h) or (yr+hr <= y) then
            return true
        else
            return false
        end
    end

    function rect:draw()
        local x, y = self.x, self.y
        local w, h = self.w, self.h
        love.graphics.rectangle('line', x, y, w, h)
    end

    return rect

end



function sex.newWorld(width, height)

    local boundary = sex.newRectangleRange(0, 0, width, height)
    boundary.funnyNumber = 67
    local quadTree = sex.newQuadTree(4, boundary)
    local world = {}
    world.quadTree = quadTree

    function world:add(item, shape, x, y)

        local body = {}
        body.item = item
        body.shape = shape
        body.x = x
        body.y = y

        self.quadTree:insert(body)

        function body:getXPos()
            return body.x
        end

        function body:getYPos()
            return body.y
        end

        function body:getTree()

        end

        function body:getPointsWorld()
            local points = self.shape.verticies
            local worldPoints = {}

            for i=1, #points do
                local currentPoint = points[i]
                local newPoint 
                if i%2 ~= 0 then
                    newPoint = currentPoint + self.x
                else
                    newPoint = currentPoint + self.y
                end

                worldPoints[i] = newPoint
            end


            return worldPoints

        end

        function body:getBoundingBoxWorld()

            if self.shape.type == "poly" or self.shape.type ==  "rect" then
                return getBoundingBoxWorldRect(self)
            end
            if self.shape.type == "circ" then
                return getBoundingBoxWorldCirc(self)
            end



           
        end

        function body:draw()
            if self.shape.type == 'rect' or self.shape.type == 'poly' then
                love.graphics.polygon('line', self:getPointsWorld())
            end
            if self.shape.type == "circ" then
                print(self.shape.x)
                print(self.shape.y)
                print(self.shape.r)
                love.graphics.circle('line', self.shape.x + self.x, self.shape.y + self.y, self.shape.r)
            end
            love.graphics.setColor(1, 0, 0)
            love.graphics.circle('fill', self.x, self.y, 2)
            love.graphics.setColor(0, 1, 0)
            local x, y, w, h = self:getBoundingBoxWorld()
            print(x, y, w, h)
            love.graphics.rectangle('line', x, y, w, h)
            love.graphics.setColor(1, 1, 1)
        end
        

    end

    function world:remove(item)
        self.quadTree:remove(item)
    end

    function world:update(item, newX, newY)
        local newX, newY = newX, newY

        item.x, item.y = newX, newY

    end

    function world:move(item, newX, newY, filterquestionmark)

    end

    function world:show()
        self.quadTree:Show()
    end

    function world:queryRange(_range)
        return self.quadTree:queryRange(_range)
    end
    


    return world
end

local function dist(x1, y1, x2, y2)

    return math.sqrt((x2 - x1)^2 + (y2-y1)^2)
    
end


--Compare Rectangle and Rectangle collision
function sex.PolygonPolygon()

end

--Compare Rectangle and Point collision
function sex.RectanglePoint(Rectangle, Point)
    local check1, check2 = false, false

    if Point.x > Rectangle.x and Point.x < Rectangle.x + Rectangle.w then
        check1 = true
    end

    if Point.y > Rectangle.y and Point.y < Rectangle.y + Rectangle.h then
        check2 = true
    end

    return (check1 == true) and (check2 == true)

end

--Compares Circle and Point collision
function sex.CirclePoint(Circle, Point)

    return dist(Point.x, Point.y, Circle.x, Circle.y) < Circle.radius
end


--Compare Circle and Circle collision
function sex.CircleCircle(Circle1, Circle2)

    return (Circle1.radius + Circle2.radius) > dist(Circle1.x, Circle1.y, Circle2.x, Circle2.y)
end

--Creates a new point
function sex.newPoint(x, y)
    local point = {}
    point.x = x
    point.y = y
    point.type = 'point'

    return point
end


--Creates a new circle
function sex.newCircleShape(x, y, r)
    local circ = {}
    circ.x = x
    circ.y = y
    circ.r = r
    circ.type = 'circ'

    return circ
end

--Create a new polygon
function sex.newPolygonShape(verticies, x, y)
    local poly = {}
    poly.verticies = verticies
    poly.x = x
    poly.y = y
    poly.type = "poly"

    return poly

end

--Creates a new rectangle polygon (shorthand for a polygon in the shape of a rectangle)
function sex.newRectangleShape(x, y, w, h)
    local verticies = {
        x + 0, y + 0,
        x + w, y + 0,
        x + w, y + h,
        x + 0, y + h
    }
    
    local rect = sex.newPolygonShape(verticies, 0, 0)
    rect.type = "rect"


    return rect
end


return sex
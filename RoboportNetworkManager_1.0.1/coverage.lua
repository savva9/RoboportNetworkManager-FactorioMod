-- Test just the footprint under the cursor. Integrate the union of clipped
-- supply squares in vertical strips so overlapping ports never count twice.
local max_radius
local function by_bottom(a,b) return a.bottom < b.bottom end

-- Look for actual holes between two covered intervals. Sweep a narrow
-- band so a drag along the edge of a one-tile slit still picks it up.
local function measure(zones,edges,tolerance)
  table.sort(edges)
  table.sort(zones,by_bottom)
  local used,gap=0,false
  for i=2,#edges do
    local a,b=edges[i-1],edges[i]
    if b>a then
      local last
      for _,z in ipairs(zones) do
        if z.a<b and z.b>a and (not last or z.top>last) then
          if last and z.bottom>last and a<tolerance and b> -tolerance
              and last<tolerance and z.bottom> -tolerance then gap=true end
          used=used+(b-a)*(z.top-math.max(last or z.bottom,z.bottom))
          last=z.top
        end
      end
    end
  end
  return used,gap
end

return function(surface, force, pos, radius)
  if radius <= 0 then return false end
  if not max_radius then
    max_radius=0
    for _,proto in pairs(prototypes.get_entity_filtered{{filter="type",type="roboport"}}) do
      max_radius=math.max(max_radius,proto.logistic_radius or 0)
    end
  end
  local reach=radius+max_radius
  local area={{pos.x-reach,pos.y-reach},{pos.x+reach,pos.y+reach}}
  local zones,edges={},{}
  local function add(port,proto)
    local r=proto.logistic_radius or 0
    local center=port.position
    local x,y=center.x-pos.x,center.y-pos.y
    local a,b=math.max(-radius,x-r),math.min(radius,x+r)
    local c,d=math.max(-radius,y-r),math.min(radius,y+r)
    if a>=b or c>=d then return end
    zones[#zones+1]={a=a,b=b,bottom=c,top=d}
    edges[#edges+1]=a
    edges[#edges+1]=b
  end
  for _,port in pairs(surface.find_entities_filtered{area=area,force=force,type="roboport"}) do
    add(port,port.prototype)
  end
  for _,port in pairs(surface.find_entities_filtered{area=area,force=force,ghost_type="roboport"}) do
    add(port,port.ghost_prototype)
  end
  local tolerance=math.min(3,radius)
  local used,gap=measure(zones,edges,tolerance)
  local total=4*radius*radius
  local fresh=total-used
  if fresh<=0 then return false,0 end
  if fresh*10>=total*7 or gap then return true,fresh/total end
  -- Transpose the same rectangles for gaps bounded on the left and right.
  for i,z in ipairs(zones) do
    z.a,z.b,z.bottom,z.top=z.bottom,z.top,z.a,z.b
    edges[2*i-1],edges[2*i]=z.a,z.b
  end
  local _,horizontal_gap=measure(zones,edges,tolerance)
  return horizontal_gap,fresh/total
end

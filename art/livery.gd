extends RefCounted
# 42 poses per uniform, three rows of 14 atlas cells.
const EDGE:=160
static func pose(id:int)->int:
	if id==8: return 0
	if id>=48 and id<64: return id-47
	if id>=68 and id<=76: return id-51
	if id>=92 and id<108: return id-66
	return -1

static func cell(index:int,realm:int,size:Vector2i)->Rect2i:
	return Rect2i(Vector2i(index%14,index/14+3*realm)*EDGE,size)

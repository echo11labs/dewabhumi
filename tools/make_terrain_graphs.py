"""Write original Material Maker ptex graphs for the eight terrain surfaces."""
import json
from pathlib import Path

SURFACES = {
    "meadow": ("384627", "667745", "869557", 28, 37),
    "dry_grass": ("514a2b", "82784b", "a69964", 31, 46),
    "bare_soil": ("493923", "786248", "9d8060", 39, 41),
    "forest_floor": ("303322", "514d31", "756341", 29, 35),
    "field_soil": ("3b2b1d", "5f4632", "846346", 28, 46),
    "worn_path": ("574635", "8a7556", "ab926b", 28, 37),
    "sediment": ("444433", "70654b", "988462", 25, 48),
    "gravel": ("49463a", "777260", "a29d87", 37, 33),
}

def rgb(value):
    return {channel: int(value[i:i+2], 16)/255 for channel,i in zip("rgb",(0,2,4))}

def graph(name, scheme):
    lo, mid, hi, sx, sy = scheme
    def node(label, kind, x, y, **parameters):
        return dict(name=label, type=kind, node_position=dict(x=x,y=y), parameters=parameters)
    def wire(source, target, port):
        return {"from":source,"from_port":0,"to":target,"to_port":port}
    gradient=dict(type="Gradient", interpolation=1, points=[
        dict(a=1,pos=pos,**rgb(value)) for pos,value in zip((.16,.50,.85),(lo,mid,hi))])
    return dict(name=name,label=name.replace("_"," ").title(),type="graph",parameters={},
                node_position={"x":0,"y":0},nodes=[
                    node("Grain","perlin",0,0,iterations=5,persistence=.64,scale_x=sx,scale_y=sy),
                    node("Palette","colorize",225,0,gradient=gradient),
                    node("Normal","normal_map",225,155,amount=.32,param0=9,param1=.99,param2=0,param3=0,param4=1,size=2),
                    node("Material","material",470,20,albedo_color=dict(type="Color",r=1,g=1,b=1,a=1),
                         size=9, metallic=0, roughness=.91, normal_scale=1, depth_scale=.065,
                         ao_light_affect=1,emission_energy=0,resolution=1,subsurf_scatter_strength=0),
                ], connections=[wire("Grain","Palette",0),wire("Grain","Normal",0),
                                wire("Palette","Material",0),wire("Normal","Material",4),
                                wire("Grain","Material",6)])

if __name__ == "__main__":
    for name, scheme in SURFACES.items():
        path = Path("assets/recovery/graphs") / f"{name}.ptex"
        path.write_text(json.dumps(graph(name,scheme),indent=2)+"\n",encoding="utf-8")


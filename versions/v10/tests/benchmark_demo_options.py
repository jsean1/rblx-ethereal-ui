import pathlib,sys,tempfile,subprocess
base=pathlib.Path(__file__).resolve().parent; project=base.parent
demo=(project/'Demo.client.luau').read_text().split('-- Review-only startup evidence:')[0].replace('local ReplicatedStorage=game:GetService("ReplicatedStorage")\nlocal UI=require(ReplicatedStorage:WaitForChild("EtherealUI"))\n','').replace('UI.new({Theme="Dark",Name="EtherealShowcase"})','UI.new({Theme="Dark",Name="EtherealShowcase",Parent=host})')
ext='''
local names=ui:GetComponents()
local function same(a,b,seen)
 if type(a)~=type(b) then return false end
 if type(a)=="function" then return true end
 if type(a)~="table" then return a==b end
 if a==b then return true end
 for k,v in pairs(a) do if not same(v,b[k],seen) then return false end end
 for k,v in pairs(b) do if a[k]==nil then return false end end
 return true
end
for _,name in ipairs(names) do assert(same(componentOptions(name),eagerComponentOptions(name),{}),"example shape differs: "..name) end
local sampleA=componentOptions("MultiSelect");sampleA.Options[1].Label="changed";
assert(componentOptions("MultiSelect").Options[1].Label=="Design","shared selection data mutated")
print("Equivalent option structure across "..#names.." registered names; fresh sample data PASS")
local function run(fn)
 local n=0;local t=os.clock()
 for _=1,100 do for _,name in ipairs(names) do local o=fn(name);if next(o) then n+=1 end end end
 return (os.clock()-t)*1000,n
end
run(eagerComponentOptions);run(componentOptions)
for i=1,5 do
 local a,b,n,m
 if i%2==1 then a,n=run(eagerComponentOptions);b,m=run(componentOptions) else b,m=run(componentOptions);a,n=run(eagerComponentOptions) end
 assert(n==m)
 print(string.format("Round %d: %d identical option requests | eager %.3f ms | selected-only %.3f ms | %.2fx",i,n,a,b,a/math.max(b,1e-6)))
end
ui:Destroy();drain()
'''
with tempfile.TemporaryDirectory() as d:
 f=pathlib.Path(d)/'run.luau';f.write_text((base/'engine_mock.luau').read_text()+'\nlocal UI=(function()\n'+(project/'EtherealUI.luau').read_text()+'\nend)()\nlocal host=Instance.new("Folder")\n'+demo+'\n'+(base/'demo_options_eager_fixture.luau').read_text()+'\n'+ext)
 subprocess.run([sys.argv[1] if len(sys.argv)>1 else 'luau',str(f)],check=True)

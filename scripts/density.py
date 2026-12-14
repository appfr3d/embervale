"""Verify high-density touch rendering and exercise multitouch on the local build."""
from playwright.sync_api import sync_playwright
with sync_playwright() as pw:
    browser=pw.chromium.launch(executable_path='/usr/bin/chromium',args=['--enable-unsafe-swiftshader','--use-angle=swiftshader'])
    page=browser.new_page(viewport={'width':1024,'height':768},has_touch=True,device_scale_factor=2,is_mobile=True)
    page.on("console",lambda msg:print(msg.text[:200]) if msg.type=="error" else None)
    page.goto("http://127.0.0.1:3000")
    page.wait_for_selector("#status",state="hidden",timeout=60000)
    page.wait_for_timeout(3200)
    page.screenshot(path="build/tablet.png",scale="css")
    session=page.context.new_cdp_session(page)
    def gesture(kind,coords):
        session.send('Input.dispatchTouchEvent',{'type':'touch'+kind,'touchPoints':[dict(x=x,y=y,id=i+1) for i,(x,y) in enumerate(coords)]})
        page.wait_for_timeout(350)
    gesture('Start',[(410,380),(610,380)])
    gesture('Move',[(350,380),(670,380)])
    gesture('End',[])
    gesture('Start',[(500,400)])
    gesture('Move',[(650,450)])
    gesture('End',[])
    page.wait_for_timeout(1100)
    page.screenshot(path="build/zoom.png",scale="css")
    browser.close()

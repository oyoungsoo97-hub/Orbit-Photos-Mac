const modal = document.querySelector("dialog")
const video = modal.querySelector("video")
document.querySelectorAll(".demo").forEach(link => {
  link.addEventListener("click", event => {
    if (!modal.showModal || event.metaKey || event.ctrlKey) return
    event.preventDefault()
    modal.showModal()
    video.currentTime = 0
    video.play().catch(() => { /* Keep the native controls available. */ })
  })
})
modal.addEventListener("close", () => video.pause())
modal.addEventListener("click", event => {
  if (event.target === modal) modal.close()
})

const tabs = document.querySelectorAll(".tabs button")
tabs.forEach(tab => tab.addEventListener("click", () => {
  tabs.forEach(item => {
    item.setAttribute("aria-pressed", String(item === tab))
    document.getElementById(item.getAttribute("aria-controls")).hidden = item !== tab
  })
}))

const share = document.getElementById("share")
const original = share.textContent
share.addEventListener("click", async () => {
  const url = document.querySelector("link[rel=canonical]").href
  try {
    if (navigator.share) return await navigator.share({ title: document.title, url })
    await navigator.clipboard.writeText(url)
    share.textContent = share.dataset.copied
    setTimeout(() => { share.textContent = original }, 2200)
  } catch (error) {
    if (error.name !== "AbortError") window.prompt(original, url)
  }
})
function showInstallNotes() {
  if (location.hash === "#install") document.querySelector("details:last-child").open = true
}
window.addEventListener("hashchange", showInstallNotes)
showInstallNotes()

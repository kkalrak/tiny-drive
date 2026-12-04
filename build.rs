fn main() {
    println!("cargo:rerun-if-changed=assets/tiny-drive.ico");
    winresource::WindowsResource::new()
        .set_icon("assets/tiny-drive.ico")
        .compile()
        .expect("could not embed the Tiny Drive icon");
}

import Foundation

func startDebug(){
    DispatchQueue.global().async{
        while let line = readLine() {
            print("we're clear. also your text: \(line)")   
        }
    }
}
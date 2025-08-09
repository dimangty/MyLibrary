// The Swift Programming Language
// https://docs.swift.org/swift-book
import RecaptchaEnterprise
import Foundation

public typealias VoidBlock = () -> Void
public typealias StringBlock = (String) -> Void


public class CapthaService
{
    var recapthaClient: RecaptchaClient?
    
    var cacheToken: String?
    var cacheTime: Date?
    
    public init() {}
    
    public func clearCache() {
        cacheTime = nil
        cacheToken = nil
        recapthaClient = nil
    }
    
    public func login(key: String, clear: Bool = false, callBack: VoidBlock?) {
      if recapthaClient != nil {
            callBack?()
            return
        }

        Recaptcha.getClient(withSiteKey: key,
                            withTimeout: 15000) {[weak self](client, error) in
            if let client = client {
                self?.recapthaClient = client
            }
            
            if let error = error as? RecaptchaError {
                let message = error.errorMessage
                print("RecaptchaClient creation error: \(message).")
            }
            
            callBack?()
        }
    }
    
    public func call(key: String, handler: @escaping StringBlock) {
        clearCache()
        if let token = cacheToken,
           let date = cacheTime {
            let delta = Date().timeIntervalSince(date)
            if delta < 60 {
                handler(token)
                return
            }
        }
        
        login(key: key) { [weak self] in
            guard let recapthaClient = self?.recapthaClient else {
              print("RecaptchaClient creation failed.")
              handler("")
              return
            }
            
            recapthaClient.execute(withAction: .login, withTimeout: 15000) {[weak self](token, error) in
                if let token = token {
                   print("Token=" + token)
                    self?.cacheToken = token
                    self?.cacheTime = Date()
                    handler(token)
                } else if let error = error {
                     print(error)
                     handler("")
                 }
            }
        }
        
        
//        handler("")
    }
    
    @available(iOS 15.0, *)
    public func call(key: String) async -> String {
        clearCache()
        return await withCheckedContinuation { continuation in
            
            login(key: key) { [weak self] in
                guard let recapthaClient = self?.recapthaClient else {
                  print("RecaptchaClient creation failed.")
                    return continuation.resume(with: Result.success(""))
                }
                
                recapthaClient.execute(withAction: .login, withTimeout: 15000) {(token, error) in
                    if let token = token {
                       print("Token=" + token)
                        return continuation.resume(with: Result.success(token))
                    } else if let error = error {
                         print(error)
                         return continuation.resume(with: Result.success(""))
                     }
                }
            }
        }
//        handler("")
    }
    
}
